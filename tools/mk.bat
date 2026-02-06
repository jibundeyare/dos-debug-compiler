@echo off

if "%1" == "" goto error

echo clear build files

if exist %1.dc1 del %1.dc1
if exist %1.dc2 del %1.dc2
if exist %1.dc3 del %1.dc3
if exist %1.dc4 del %1.dc4
if exist %1.com del %1.com
if exist %1.log del %1.log
if exist debug.log del debug.log

echo process includes

rem create an environment variable with the cli args
rem @warning the environment variable name must be uppercase
set ARGS=inc %1.asm %1.dc1 %2 %3 %4 %5 %6 %7 %8 %9

qbasic /run inc.bas

echo prepare debug code

rem create an environment variable with the cli args
rem @warning the environment variable name must be uppercase
set ARGS=dcp %1.dc1 %1.dc2 %2 %3 %4 %5 %6 %7 %8 %9

if exist %1.dc1 qbasic /run dcp.bas

echo create debug log file

if exist %1.dc2 debug < %1.dc2 > %1.dc3

rem find errors
type %1.dc3 | find /n /i "Erreur"

rem create a copy if the debug log file
copy %1.dc3 debug.log

echo resolve debug code

rem create an environment variable with the cli args
rem @warning the environment variable name must be uppercase
set ARGS=dcr %1.dc2 %1.dc3 %1.dc4 %1.com %2 %3 %4 %5 %6 %7 %8 %9

if exist %1.dc3 qbasic /run dcr.bas

echo compile program file

if exist %1.dc4 debug < %1.dc4 > %1.log

if exist %1.log echo compile log: %1.log

rem find errors
type %1.log | find /n /i "Erreur"

rem destroy the environment variable
set ARGS=

goto end

:error
echo usage:
echo %0 [debug asm file]
echo. 
echo example: with debug asm file foo.asm
echo %0 foo

:end

