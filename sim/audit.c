/* Runs the launcher's own size check on a game with a given kind of memory after it. */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
typedef unsigned short u16; typedef unsigned char u8; typedef unsigned int u32;
static u8 m[0x300000];
#define ROM 0
#define REG8(a) m[a]
#define REG(a) ((u16)(m[a]<<8|m[(a)+1]))
#define SMALL
#include "../host/sizes_list.h"
#include "../host/size.h"
/* audit tailfile... < list of games: one line per game, fingerprint, type, then a size per tail */
int main(int n,char **v) {
    static u8 t[8][0x200000]; char p[600];
    for(int i=1;i<n;i++) { FILE *f=fopen(v[i],"rb"); if(!f||fread(t[i],1,0x200000,f)!=0x200000) return 1; fclose(f); }
    while(fgets(p,600,stdin)) {
        p[strcspn(p,"\r\n")]=0; static u8 g[0x200000]; FILE *f=fopen(p,"rb"); if(!f) return 2; size_t z=fread(g,1,0x200000,f); fclose(f);
        for(int i=1;i<n;i++) {
            memcpy(m,g,z); memcpy(m+z,t[i],0x200000-z);
            if(i==1) printf("%04x %d",fingerprint(),codemasters());
            printf(" %d",32<<detect_size());
        }
        puts("");
    }
}
