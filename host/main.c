/* SPDX-License-Identifier: GPL-3.0-or-later */
typedef unsigned short u16;
typedef unsigned char u8;
typedef unsigned long u32;
#define REG8(a) (*(volatile u8 *)(a))
#define REG(a) (*(volatile u16 *)(a))
#define CTRL (*(volatile u32 *)0xc00004)
#define VREG REG(0xc00004)
#define DATA REG(0xc00000)
#define CART(n) REG(0x3e0000+2*(n))
#define PIXELS 0x300000UL
#define FONT 0x680          /* 128 characters at d000 */
#define BANDS 0x5e0         /* 18 tiles behind the picture, one for each row of it, at bc00 */
#define OVERLAYS (CART(6)&0x7f)
#define FADING (CART(6)&0x100)
#define SWAPPING (CART(6)&0x200)  /* the game swaps colours partway down, so palette line 2 is part of the picture */
#define TEXT 0x4000         /* palette line 2 */
#define ROM 0x8000UL        /* the game follows this 32 KiB launcher */
#include "splash.h"
#define SMALL __attribute__((optimize("Os"),noinline))

#include "bezel.h"
/* Video memory: 0000 picture tiles, 2d00 overlay tiles, 3300 bezel tiles,
   c000 plane B (bezel), d000 font, e000 plane A (picture), f400 scroll, f800 sprites.
   Both planes are scrolled up four lines. The picture is lines 36-179, columns 6-25. The bezel is
   lines 21-198. The display switches on during its black line 20 and off at line 199. The backdrop
   stays black throughout, because it also fills the side borders of the television picture. The bezel has priority, so stray
   sprite pixels stay behind it. Behind the picture is a layer in the game's background colour. Each of its
   lines can have its own, from palette line 2, for games that change it as the picture is drawn. */
#define BEZEL 408

static u32 vram(u16 a) { return 0x40000000UL|((u32)(a&0x3fff)<<16)|(a>>14); }
/* A reading taken just as the counter moves can be wrong. With 1.4 that switched the display off 2, 4 or 6 lines early in
   about one refresh in 50 on a console, and the bottom of the bezel flickered. So two readings in a row must agree. */
static u16 glance(void) { return REG(0xc00008)>>8; }     /* unconfirmed */
static u16 line(void) {
    u16 a=glance(),b;
    while((b=glance())!=a) a=b;
    return a;
}
/* Display on as line y begins. The chip fetches the first columns of a line just before it, about 77 cycles after
   the line counter moves. Switched on later than that, it shows stray dots at the left (seen on a console with 1.0,
   which took 66 to 130). This takes about 20 to 40.
   Call it only once the line before has been confirmed. The next change is then the right one, so even a wrong
   reading taken during it comes at the right time, and one reading is enough. */
static void at_next(u8 y,u16 v) {
    __asm__ volatile("1: cmp.b (%0),%1; bhi.s 1b; move.w %2,(%3)"
        :: "a"(0xc00008),"d"(y),"d"(v),"a"(0xc00004) : "cc","memory");
}
/* The same at the next change, whichever line it is. Everything is loaded first, so the change can't slip through between
   the check and the wait. If it has already come, start again from the new line. */
static void at_change(u16 v) {
    u8 y,ok;
    do {
        y=line();
        __asm__ volatile("moveq #0,%0; cmp.b (%1),%2; bne.s 2f; 1: cmp.b (%1),%2; beq.s 1b; move.w %3,(%4); moveq #1,%0; 2:"
            : "=&d"(ok) : "a"(0xc00008),"d"(y),"d"(v),"a"(0xc00004) : "cc","memory");
    } while(!ok);
}
static void at_line(u8 y,u16 v) { while(line()<y-1) {} at_next(y,v); }
static void vblank(void) { while(line()>=224){} while(line()<224){} }
static void text(u16 x,u16 y,const char *s) {
    CTRL=vram(0xe000+((y+5)*32+x+6)*2);          /* cells inside the window, 20 by 18 */
    while(*s) DATA=TEXT|(FONT+(u8)*s++);
}
static u8 phase(u8 th) {
    REG8(0xa10003)=th;
    __asm__ volatile("nop; nop; nop; nop; nop; nop; nop; nop" ::: "memory");
    return REG8(0xa10003);
}
/* Bits: start 7, button 2 5, button 1 4, right 3, left 2, down 1, up 0.
   B or A is button 1. C is button 2. */
static u8 poll(void) {
    u8 hi=~phase(0x40),lo=~phase(0);
    phase(0x40);
    return (hi&0x3f)|(lo&0x10)|((lo&0x20)<<2);
}
static void service_pad(void) { if(CART(5)&1) CART(3)=poll(); }

static const char *const names[]={"32","64","128","256","512","1024","2048","4096"};
#include "sizes_list.h"
#include "size.h"
static u16 sega_header(void) {
    static const char tag[]="TMR SEGA";
    for(u16 i=0;i<8;i++) if(rom8(0x7ff0+i)!=(u8)tag[i]) return 0;
    return 1;
}
SMALL static void show(u16 size,u16 code) {
    u16 n=size<2?2:size<5?3:4,x=(code?2:5)-(n>>1);
    text(1,16,"                  ");
    text(x,16,names[size]); text(x+n+1,16,"KIB"); text(x+n+5,16,code?"CODEMASTERS":"SEGA");
}
/* Loading screen, drawn inside the bezel. The game is already in memory by now, so the
   track shows the wait for the setup button rather than a file copy. */
static u16 scale(u16 v,u16 k) { __asm__("mulu.w %1,%0" : "+d"(v) : "d"(k) : "cc"); return v>>3; }
SMALL static void fade(u16 k) {                            /* 0 black to 8 full */
    CTRL=0xc0000000;
    for(u16 i=0;i<16;i++) {
        u16 c=splash_pal[i],v=0;
        for(u16 b=1;b<12;b+=4) v|=scale((c>>b)&7,k)<<b;
        DATA=v;
    }
    CTRL=0xc0420000; DATA=(k>>3)<<9;                 /* line 2: behind the picture */
    u16 x=scale(5,k)<<1;
    CTRL=0xc05e0000; DATA=x|(x<<4)|(x<<8);          /* line 2: text */
}
static void egg(u16 x,u16 frame) {
    CTRL=vram(0xf800); DATA=128+36+BAR_ROW*8-15; DATA=0x0500; DATA=EGG_TILE+frame*4; DATA=128+48+x;
}
static u16 held;
static void cell(u16 x,u16 y,u16 v) { CTRL=vram(0xe000+((y+5)*32+x+6)*2); DATA=v; }
/* Turbo is the option people want, so B switches it at any time while the loading screen shows. */
static u16 turbo,b_up,linger;
static void draw_turbo(void) { const u16 *c=turbo_cells+turbo*48; for(u16 y=13;y<16;y++) for(u16 x=2;x<18;x++) cell(x,y,*c++); }
static void turbo_button(void) {
    u16 b=~phase(0x40)&0x10;
    if(b && b_up) { turbo^=1; draw_turbo(); linger=50; }
    b_up=!b;
}
static void frames(u16 n) { for(;n;n--) { vblank(); turbo_button(); if(poll()&0x20) held=1; if(linger) linger--; } }
static void draw_bezel(void);
static void draw_map(void);
static u16 plain;                                    /* no bezel, just black round the picture */
SMALL static void draw_splash(void) {
    CTRL=vram(FONT*32);
    for(u16 c=0;c<128;c++) for(u16 r=0;r<8;r++) {
        u8 b=c>=32 && c<96?font_bits[(c-32)*8+r]:0; u32 v=0;
        for(u16 i=0;i<8;i++) { v<<=4; if(b&0x80) v|=15; b<<=1; }
        *(volatile u32 *)0xc00000=v;
    }
    CTRL=vram(BANDS*32);
    for(u16 i=0;i<18*16;i++) DATA=0x1111;
    CTRL=vram(0);
    for(u16 i=0;i<SPLASH_TILES*8;i++) *(volatile u32 *)0xc00000=splash_tiles[i];
    const u16 *m=splash_map; u16 x=0,y=0,n;
    while((n=*m++)) { u16 v=*m++; for(;n;n--) { cell(x,y,v); if(++x==20) { x=0; y++; } } }
}
static void wink(const u16 *c) { for(u16 i=0;i<8;i++) cell(8+(i&3),2+(i>>2),c[i]); }
/* What games are told about where the handheld was sold. Auto goes by the Mega Drive: bit 7 of its version register
   is clear on a Japanese one. */
static u16 japan(u16 region) { return region?region==1:!(REG8(0xa10001)&0x80); }
SMALL static void show_region(u16 region) {
    text(1,11,"                  "); text(1,12,"                  ");
    text(1,11,"A REGION");
    text(10,region?11:12,japan(region)?"JAPAN":"OVERSEAS");
    if(!region) text(10,11,"AUTO");
}
static void show_bezel(void) { text(1,10,"UP BEZEL"); text(10,10,plain?"OFF":"ON "); }
SMALL static u16 setup(void) {
    static const u8 roll[4]={0,1,0,2};
    u16 size=detect_size(),code=codemasters(),region=0;
    fade(0); draw_bezel(); draw_splash(); draw_turbo();
    show(size,code); text(17,0,"1.6");
    u8 made=rom8(0x7fff)>>4;
    u16 sms=sega_header() && (made==3 || made==4);
    text(1,17,sms?"MASTER SYSTEM GAME":"  C MORE OPTIONS  ");
    egg(10,0);
    vblank(); VREG=0x8144;                           /* the bezel comes first, its screen dark */
    frames(10);
    for(u16 k=1;k<=8;k++) { frames(1); fade(k); }
    for(u16 f=0;f<128 && !held;f++) {               /* about two seconds, time enough to press a button */
        frames(1);
        egg(10+f,roll[(f>>3)&3]);
        if((f&7)==7) cell(2+(f>>3),BAR_ROW,LIT_CELL);
    }
    while(linger && !held) frames(1);                /* time to see the last change */
    if(!held) {
        egg(137,0); frames(5); egg(137,3); frames(6); egg(137,4); wink(wink_cells);
        frames(sms?90:14); wink(open_cells); frames(5);
    }
    if(held) {
        text(0,16,"<"); text(19,16,">"); text(1,17,"C TYPE  START PLAY");
        CTRL=vram(0xf800); DATA=0;                   /* no egg: its track makes way for the region */
        text(0,12," "); text(19,12," "); show_region(region); show_bezel();
        u8 old=255; u16 a_old=1;
        for(;;) {
            vblank(); turbo_button();
            u8 keys=poll(),edge=keys&~old; old=keys;
            u16 a=~phase(0)&0x10; phase(0x40);
            if(a && !a_old) { if(++region==3) region=0; show_region(region); }
            a_old=a;
            if(edge&8) size=size==7?0:size+1;
            if(edge&4) size=size?size-1:7;
            if(edge&3) { plain^=1; draw_map(); show_bezel(); }
            if(edge&0x20) code^=1;
            if(edge&0x2c) show(size,code);
            if(edge&0x80) break;
        }
        do vblank(); while(poll());
    }
    u16 mode=(japan(region)<<10)|(turbo<<9)|(code<<8)|((2u<<size)-1);
    CART(4)=mode;
    for(u16 k=8;k--;) { vblank(); fade(k); }
    vblank(); CTRL=vram(0xf800); DATA=0; DATA=0; DATA=0; DATA=0;
    return CART(4)==mode;
}
static void fail(u16 c) { CTRL=0xc0000000; DATA=c; VREG=0x8700; VREG=0x8104; for(;;){} }

/* One VDP block copy: length, source, then the command, all sent from work RAM. */
struct dma { u16 len_hi,len_lo,src_lo,src_mid,src_hi,step; u32 cmd; };
static void set_dma(struct dma *d,u16 words,u32 from,u32 cmd) {
    u32 w=(PIXELS>>1)+from;
    d->len_hi=0x9400|(words>>8); d->len_lo=0x9300|(words&255);
    d->src_lo=0x9500|(w&255); d->src_mid=0x9600|((w>>8)&255); d->src_hi=0x9700|(w>>16);
    d->step=0x8f02; d->cmd=cmd|0x80;
}
static inline void run_dma(const struct dma *d,u16 n) {
    n--;
    __asm__ volatile("1: move.l (%0)+,(%2)\n\tmove.l (%0)+,(%2)\n\tmove.l (%0)+,(%2)\n\t"
        "move.w (%0)+,(%2)\n\tmove.w (%0)+,(%2)\n\tdbra %1,1b"
        : "+a"(d),"+d"(n) : "a"(0xc00004) : "cc","memory");
}
/* One refresh, in console lines of 0-261. Sending costs a line per 167 bytes with the display off and
   per 16 bytes with it on. The most a picture can take is 14,634 bytes: 360 tiles, 48 overlay tiles,
   the map, colours and sprites. A changing background adds 18 tiles and 14 colours, but then there are at most
   30 overlay tiles, so that comes to less. A colour swap adds 14 colours, 28 bytes, to the most.
     199  the display goes off, the backdrop becomes the shell colour, tiles 0-61 go
     213  the backdrop becomes black, tiles 62-176 go
     236  the colours go, inside vertical sync, where their dots can't be seen
          tiles 177-293, overlay tiles, map and sprites go, until about line 278
     20   (282) the display comes on
          tiles 294-359, the bottom of the picture, go before the beam reaches them. The first is
          needed by line 148 and the last by line 172. They are in by about line 155.
   The 68000 is halted while a block is copied, so nothing may run across lines 199, 213 or 20. */
#define TOP 20
#define END 199
#define EDGE 213
#define LATE 294
static struct dma list[12];
static void build_list(void) {
    set_dma(&list[0],62*16,0,vram(0));
    set_dma(&list[1],115*16,62*16,vram(62*32));
    set_dma(&list[2],32,0x1f00,0xc0000000);
    set_dma(&list[3],1,0x1f00,0xc0420000);           /* line 2: behind the picture */
    set_dma(&list[4],(LATE-177)*16,177*16,vram(177*32));
    set_dma(&list[5],0,360*16,vram(360*32));
    set_dma(&list[6],17*32+20,0x1c00,vram(0xe000+(5*32+6)*2));
    set_dma(&list[7],0,0x2000,vram(0xf800));
    set_dma(&list[8],18*16,0x2400,vram(BANDS*32));   /* only while the colour changes down the picture */
    for(u16 i=0;i<3;i++) set_dma(&list[9+i],22*16,(LATE+22*i)*16,vram((LATE+22*i)*32));
}
/* One refresh from line 199 to the last late tile. Returns whether there was a new picture. */
static u16 refresh(void) {
    u16 y,fading=0,more=0;
    while(line()<END-4) service_pad();                 /* reading the pad can take over two lines */
    at_line(END,0x8114);
    CART(10)=1;                                      /* the handheld times itself by this */
    u16 fresh=CART(7)&1;
    if(fresh) {
        u16 n=OVERLAYS,t=n?n*16:16,s=n?n*4:4;
        fading=FADING; more=fading|SWAPPING;
        list[3].len_lo=0x9300|(more?15:1); list[3].src_lo=0x9500|(more?0x21:0);
        list[5].len_hi=0x9400|(t>>8); list[5].len_lo=0x9300|(t&255);
        list[7].len_hi=0x9400|(s>>8); list[7].len_lo=0x9300|(s&255);
        run_dma(list,1);
    }
    do y=line(); while(y>=TOP && y<EDGE);       /* the counter can step back a line */
    if(fresh) run_dma(list+1,fading?8:7);                /* colours land in vertical sync */
    do y=line(); while(y<1 || y>=END);          /* 0 can step back to 255, which would end the next wait */
    at_line(TOP,0x8154);
    if(fresh) for(u16 i=9;i<12;i++) { service_pad(); run_dma(list+i,1); }
    return fresh;
}

/* From here to copy_cpu is the fallback if block copies prove unreliable: the 68000 does the copying.
   Only the picture shows, with the bezel either side of it. */
static u16 top,bottom,on,open,timed;
/* This copy takes most of a refresh, so it keeps up only if each picture is ready well before the display goes
   off. Timing the handheld from line 99 instead of 199 puts it in the middle of what works. */
#define EARLY 99
static void show_now(void) {
    if(!open) return;
    at_change(0x8154); on=1;
}
static void hide(void) { VREG=0x8114; on=0; }
/* This runs often, and the copy has little time to spare. So a reading is confirmed only if it calls for something. */
static void check(void) {
    u16 y=glance();
    if((y>=EARLY && y<EARLY+40)==timed && (on || y<top || y>=bottom)) return;
    y=line();
    if(y<EARLY || y>=EARLY+40) timed=0; else if(!timed) { CART(10)=1; timed=1; }
    if(!on && y>=top && y<bottom) show_now();
}

static u16 coloured;
static void colours(void) {
    const volatile u32 *s=(const volatile u32 *)(PIXELS+0x1f00*2);
    CTRL=0xc0000000; for(u16 i=0;i<16;i++) *(volatile u32 *)0xc00000=s[i];
    CTRL=0xc0420000;
    if(FADING|SWAPPING) { const volatile u16 *q=(const volatile u16 *)(PIXELS+0x1f21*2); for(u16 i=0;i<15;i++) DATA=q[i]; }
    else DATA=REG(PIXELS+0x1f00*2);
    coloured=1;
}
static inline __attribute__((always_inline)) void put(u32 cmd,u32 from,u16 longs) {
    const volatile u32 *s=(const volatile u32 *)(PIXELS+from*2);
    CTRL=cmd;
    for(u16 n=longs>>3;n;n--) __asm__ volatile(".rept 8\n\tmove.l (%0)+,(%1)\n\t.endr" : "+a"(s) : "a"(0xc00000) : "memory");
    for(u16 n=longs&7;n;n--) *(volatile u32 *)0xc00000=*s++;
    if(!coloured) { u16 y=glance(); if(y>=232 && y<242 && (y=line())>=232 && y<242) colours(); }
    check();
}
static void copy_cpu(void) {
    u16 n=OVERLAYS;
    coloured=0;
    if(FADING) for(u16 i=0;i<18;i+=6) put(vram((BANDS+i)*32),0x2400+i*16,48);
    for(u16 r=0;r<18;r++) put(vram(0xe000+((r+5)*32+6)*2),0x1c00+r*32,10);
    for(u16 i=0;i<48;i+=16) put(vram(0xf800+i*8),0x2000+i*4,32);
    for(u16 i=0;i<n;i+=4) put(vram((360+i)*32),(360+i)*16,32);
    for(u16 i=0;i<360;i+=4) put(vram(i*32),i*16,32);
    if(!coloured) colours();
}
static u16 verify(void) {
    const volatile u16 *s=(const volatile u16 *)PIXELS;
    CTRL=0x00000000;
    for(u16 n=(360+OVERLAYS)*16;n;n--) if(DATA!=*s++) return 0;
    CTRL=0x20000003;                             /* e000 */
    for(u16 i=0;i<(5*32+6);i++) (void)DATA;
    s=(const volatile u16 *)(PIXELS+0x1c00*2);
    for(u16 i=0;i<20;i++) if(DATA!=*s++) return 0;
    return 1;
}
SMALL static void draw_map(void) {
    const u16 *m=bezel_map; u16 x=0,y=3,n;
    while((n=*m++)) {
        u16 v=*m++; v=v==0xffff?TEXT|(BANDS+y-5):0xe000|((plain?0:v)+BEZEL);
        for(;n;n--) { CTRL=vram(0xc000+(y*32+x)*2); DATA=v; if(++x==32) { x=0; y++; } }
    }
}
SMALL static void draw_bezel(void) {
    CTRL=vram(BEZEL*32);
    for(u16 i=0;i<BEZEL_TILES*8;i++) *(volatile u32 *)0xc00000=bezel_tiles[i];
    CTRL=0x40000010; DATA=4; DATA=4;              /* both planes up four lines */
    CTRL=vram(0xe000);
    for(u16 i=0;i<1024;i++) DATA=FONT;            /* clear outside the picture */
    CTRL=vram(0xc000);
    for(u16 i=0;i<1024;i++) DATA=0xe000|BEZEL;   /* tile 0 is solid black */
    draw_map();
    CTRL=0xc0600000;
    for(u16 i=0;i<16;i++) DATA=bezel_pal[i];
    CTRL=vram(0xf800); DATA=0; DATA=0; DATA=0; DATA=0;
}
void main(void) {
    if(CART(0)!=0x4747 || CART(1)!=11) fail(0x00e);   /* red: wrong mapper */
    VREG=0x8104; VREG=0x8731;
    if(!setup()) fail(0xe0e);                        /* magenta: no readback */
    u16 cpu=~phase(0)&0x10; phase(0x40);             /* hold A: no block copies */
    REG(0xa11100)=0x100;                             /* keep the Z80 off the bus */
    build_list();
    /* The handheld's timing waits until the first of these, then keeps step. */
    u16 start=cpu?EARLY:END;
    while(line()>=start || line()<TOP) {}
    while(line()<start) {}
    CART(10)=1; CART(3)=0; CART(2)=1;
    /* Read the first picture back from video memory. The page is kept until then. */
    for(u16 i=0;!cpu;i++) {
        while(!refresh()) {}
        if(verify()) break;
        if(i) cpu=1;
    }
    if(!cpu) {
        CART(9)=1;
        for(;;) if(refresh()) CART(9)=1;
    }
    top=31; bottom=181;
    while(!(CART(7)&1)) {}
    while(line()!=bottom) {}
    hide(); CART(9)=1;
    for(;;) {
        u16 y=line();
        /* Only the bottom edge ends the picture. The counter can step back a line. */
        if(on && y<bottom) { service_pad(); check(); continue; }
        if(on) {
            hide();
            if(CART(7)&1) { copy_cpu(); CART(9)=1; open=1; }
        } else if(!open) {                       /* first picture */
            if(y>=bottom && (CART(7)&1)) on=1;
            continue;
        }
        check();
    }
}
