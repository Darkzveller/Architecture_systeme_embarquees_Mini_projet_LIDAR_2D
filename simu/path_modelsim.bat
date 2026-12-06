@echo off
powershell.exe -NoProfile -Command "''; $q = [string][char]34; $q + ((Get-Location).Path -replace '\\','/') + $q; ''"
pause
REM ''; '"' + ((pwd).Path -replace '\\','/') + '"' ; ''