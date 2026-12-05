<#
    Astra Cleaner Optimizations
    Otimizador e limpador para Windows 10/11 com desfazer real (restaura o estado anterior do SEU PC).

    Execute como Administrador:
        powershell -NoProfile -ExecutionPolicy Bypass -File .\AstraCleaner.ps1

    Arquivo gerado por build.ps1 - edite os arquivos em src\ e config\, não este.
    Licença: MIT (veja LICENSE). Inspirado no conceito do WinUtil (Chris Titus Tech, MIT);
    nenhum código do WinUtil foi copiado.
#>
param([switch]$Maintenance)
