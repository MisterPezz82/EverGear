/* SPDX-License-Identifier: GPL-3.0-or-later
   How big is the game, and which kind of cartridge? The EverDrive leaves the game in memory
   without its length, and what follows it is unknown. Sizes are 0-7 for 32-4096 KiB.
   Only the list or the player picks the top two: nothing in memory gives those away.
   sim/audit.c runs this same code on the PC against a whole library. */
static u8 rom8(u32 a) { return REG8(ROM+a); }
/* A fingerprint of the header and four places in the first 32 KiB. */
static u16 fingerprint(void) {
    static const u16 at[4]={0x9de,0x29fe,0x412e,0x7980};
    u16 h=SIZE_SEED;
    for(u16 i=0;i<12;i++) {
        h=(u16)(h<<5)|(h>>11);
        h+=i<8?REG(ROM+0x7ff0+i*2):REG(ROM+at[i-8]);
    }
    return h;
}
/* Padding or a repeat above each size. Returns 5 when there is neither. */
SMALL static u16 blank_above(void) {
    for(u16 i=0;i<5;i++) {
        u32 n=0x8000UL<<i; u16 fill=REG(ROM+n),flat=1,repeat=1;
        for(u16 j=0;j<128 && (flat|repeat);j++) {
            u32 k=(j*246u)&32766;
            u16 v=REG(ROM+n+k);
            if(v!=fill) flat=0;
            if(v!=REG(ROM+k)) repeat=0;
        }
        for(u16 j=1;flat && j<64;j++)
            if(REG(ROM+n+((0x100000UL-n)>>7)*j*2)!=fill) flat=0;
        if(flat|repeat) return i;
    }
    return 5;
}
static u16 codemasters(void) {
    u16 sum=rom8(0x7fe6)|(rom8(0x7fe7)<<8),inv=rom8(0x7fe8)|(rom8(0x7fe9)<<8);
    return sum && (u16)(sum+inv)==0;
}
/* Games in the list first, then the page count in a Codemasters header, then blank memory.
   Otherwise 512 KiB: few games are bigger, and most smaller ones work with it too. */
SMALL static u16 detect_size(void) {
    u16 h=fingerprint(),i=0;
    for(u16 s=0;s<8;s++) for(;i<size_end[s];i++) if(size_list[i]==h) return s;
    if(codemasters()) for(u16 s=0;s<6;s++) if(rom8(0x7fe0)==(2u<<s)) return s;
    h=blank_above();
    return h==5?4:h;
}
