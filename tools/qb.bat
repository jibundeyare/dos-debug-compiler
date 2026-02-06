@echo off

rem create an environment variable with the cli args
rem @warning the environment variable name must be uppercase
set ARGS=%1 %2 %3 %4 %5 %6 %7 %8 %9

qbasic /run %1.bas

rem destroy the environment variable
set ARGS=

