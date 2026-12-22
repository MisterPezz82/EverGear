/* SPDX-License-Identifier: GPL-3.0-or-later */
    .section .vectors,"a"
    .long 0x00fffffc
    .long _start
    .rept 62
    .long exception
    .endr
    .section .header,"a"
    .ascii "SEGA MEGA DRIVE "
    .ascii "(C)GEAR    2026 "
    .ascii "EVERGEAR - HANDHELD PLAYER                      "
    .ascii "EVERGEAR - HANDHELD PLAYER                      "
    .ascii "GM EVGEAR0-001"
    .word 0
    .ascii "J               "
    .long 0
    .long 0x00103fff
    .long 0x00ff0000
    .long 0x00ffffff
    .ascii "            "
    .ascii "            "
    .ascii "EverGear handheld FPGA                  "
    .ascii "JUE             "
#include "se_boot.inc"
