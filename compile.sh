#!/bin/bash
yasm -g dwarf2 -f elf64 $1 -o out.o
ld -g out.o -o $2