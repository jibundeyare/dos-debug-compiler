#!/bin/bash

cp -r ./tools ./floppy
cp -r ./asm ./floppy

cp tools/dcp.bas ./floppy/asm
cp tools/dcr.bas ./floppy/asm
cp tools/inc.bas ./floppy/asm
cp tools/clean.bat ./floppy/asm
cp tools/mk.bat ./floppy/asm

