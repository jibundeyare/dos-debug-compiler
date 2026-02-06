@echo off

if exist test.bas del test.bas

call qb inc src\test.b test.bas

