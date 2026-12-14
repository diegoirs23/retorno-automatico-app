@echo off
title Instalador do Retorno Automatico
rem Baixa e roda o instalador atual (instalar.ps1) do site do Retorno Automatico.
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $f=Join-Path $env:TEMP 'retorno-instalar.ps1'; try { Invoke-WebRequest -UseBasicParsing 'https://diegoirs23.github.io/retorno-automatico-app/instalar.ps1' -OutFile $f; & $f } catch { Write-Host 'Nao consegui baixar o instalador. Confira a internet.' -ForegroundColor Red; Read-Host 'Aperte Enter para fechar' }"
