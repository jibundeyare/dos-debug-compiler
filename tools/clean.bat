@echo off

if "%1" == "" goto delete_all

echo clear build files for '%1'

if exist %1.dc1 del %1.dc1
if exist %1.dc2 del %1.dc2
if exist %1.dc3 del %1.dc3
if exist %1.dc4 del %1.dc4
if exist %1.log del %1.log

goto end

:delete_all

echo clear all build files

if exist *.dc1 del *.dc1
if exist *.dc2 del *.dc2
if exist *.dc3 del *.dc3
if exist *.dc4 del *.dc4
if exist *.log del *.log

:end

