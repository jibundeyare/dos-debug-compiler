@echo off

if exist dcp.bas del dcp.bas
if exist dcr.bas del dcr.bas

call qb inc src\dcp.b dcp.bas
call qb inc src\dcr.b dcr.bas

