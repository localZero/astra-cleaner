@echo off
:: Abre o Astra Cleaner Optimizations como Administrador
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -STA -File \"%~dp0AstraCleaner.ps1\"'"
