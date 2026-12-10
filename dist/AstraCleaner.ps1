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
$AstraVersion = '1.8.0'
$AstraTweaksJson = @'
{
  "version": 1,
  "categories": [
    "Desempenho",
    "Jogos",
    "Sistema",
    "Privacidade",
    "Interface",
    "Rede",
    "Cuidado",
    "Correções",
    "Extremo"
  ],
  "tweaks": [
    {
      "id": "power-ultimate",
      "name": "Plano de energia Desempenho Máximo",
      "category": "Desempenho",
      "description": "Cria e ativa um plano 'Astra Desempenho Máximo' (baseado no Ultimate Performance). Evita que a CPU reduza o clock. Em notebooks, gasta mais bateria. Desfazer volta exatamente ao plano que estava ativo antes.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "special": "powerplan"
    },
    {
      "id": "hibernation-off",
      "name": "Desativar hibernação (libera espaço em disco)",
      "category": "Desempenho",
      "description": "Remove o arquivo hiberfil.sys (geralmente vários GB) e desativa a Inicialização Rápida. Não use se você hiberna o PC/notebook.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "special": "hibernation"
    },
    {
      "id": "background-apps",
      "name": "Bloquear apps da Store em segundo plano",
      "category": "Desempenho",
      "description": "Impede que apps UWP/Store fiquem rodando em segundo plano consumindo RAM e CPU. Apps comuns (.exe) não são afetados.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\BackgroundAccessApplications",
          "name": "GlobalUserDisabled",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Search",
          "name": "BackgroundAppGlobalToggle",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "startup-delay",
      "name": "Remover atraso de inicialização dos programas",
      "category": "Desempenho",
      "description": "O Windows atrasa propositalmente os programas de inicialização. Isso faz eles abrirem logo após o login.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Serialize",
          "name": "StartupDelayInMSec",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "sysmain-manual",
      "name": "SysMain (Superfetch) em manual",
      "category": "Desempenho",
      "description": "Reduz uso de disco em segundo plano em PCs com HD lento ou pouca RAM. Em SSD rápido o ganho é pequeno e o primeiro carregamento de apps pode ficar um pouco mais lento.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "services": [
        {
          "name": "SysMain",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "search-indexing-manual",
      "name": "Indexação de pesquisa em manual",
      "category": "Desempenho",
      "description": "Para o indexador do Windows Search, que usa disco e CPU. A pesquisa de arquivos no Explorer fica mais lenta.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "services": [
        {
          "name": "WSearch",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "services-manual",
      "name": "Serviços pouco usados em manual",
      "category": "Desempenho",
      "description": "Coloca em Manual (inicia só quando necessário) serviços que raramente são usados: Mapas offline, Assistente de Compatibilidade, Rastreamento de Links, Demonstração de varejo e Fax.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "services": [
        {
          "name": "MapsBroker",
          "startup": "Manual"
        },
        {
          "name": "PcaSvc",
          "startup": "Manual"
        },
        {
          "name": "TrkWks",
          "startup": "Manual"
        },
        {
          "name": "RetailDemo",
          "startup": "Manual"
        },
        {
          "name": "Fax",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "game-dvr",
      "name": "Desativar Game DVR (gravação em segundo plano)",
      "category": "Jogos",
      "description": "Desliga a gravação contínua da Xbox Game Bar, que custa FPS. Capturas manuais pelo Game Bar deixam de funcionar.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_Enabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\GameDVR",
          "name": "AppCaptureEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\GameDVR",
          "name": "AllowGameDVR",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "game-priority",
      "name": "Prioridade de CPU/GPU para jogos (MMCSS)",
      "category": "Jogos",
      "description": "Ajusta o agendador multimídia para reservar menos CPU a tarefas de fundo e dar prioridade alta a jogos.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile",
          "name": "SystemResponsiveness",
          "type": "DWord",
          "value": 10
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile\\Tasks\\Games",
          "name": "GPU Priority",
          "type": "DWord",
          "value": 8
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile\\Tasks\\Games",
          "name": "Priority",
          "type": "DWord",
          "value": 6
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile\\Tasks\\Games",
          "name": "Scheduling Category",
          "type": "String",
          "value": "High"
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile\\Tasks\\Games",
          "name": "SFIO Priority",
          "type": "String",
          "value": "High"
        }
      ]
    },
    {
      "id": "hags",
      "name": "Agendamento de GPU acelerado por hardware",
      "category": "Jogos",
      "description": "Ativa o HAGS, que pode reduzir latência em GPUs recentes (NVIDIA GTX 1000+ / AMD RX 5000+). Em GPUs antigas não tem efeito.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\GraphicsDrivers",
          "name": "HwSchMode",
          "type": "DWord",
          "value": 2
        }
      ]
    },
    {
      "id": "mouse-accel",
      "name": "Desativar aceleração do mouse",
      "category": "Jogos",
      "description": "Desliga 'Aumentar precisão do ponteiro'. A mira fica 1:1 com o movimento físico do mouse.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Mouse",
          "name": "MouseSpeed",
          "type": "String",
          "value": "0"
        },
        {
          "path": "HKCU\\Control Panel\\Mouse",
          "name": "MouseThreshold1",
          "type": "String",
          "value": "0"
        },
        {
          "path": "HKCU\\Control Panel\\Mouse",
          "name": "MouseThreshold2",
          "type": "String",
          "value": "0"
        }
      ]
    },
    {
      "id": "fast-startup-off",
      "name": "Desativar Inicialização Rápida",
      "category": "Sistema",
      "description": "Faz o desligar ser um desligamento completo. Resolve vários problemas de drivers e atualizações; o boot pode ficar alguns segundos mais lento.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Power",
          "name": "HiberbootEnabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "error-reporting",
      "name": "Desativar Relatório de Erros do Windows",
      "category": "Sistema",
      "description": "Para de coletar e enviar relatórios de falha para a Microsoft (economiza disco e CPU após travamentos).",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\Windows Error Reporting",
          "name": "Disabled",
          "type": "DWord",
          "value": 1
        }
      ],
      "services": [
        {
          "name": "WerSvc",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "telemetry",
      "name": "Reduzir telemetria",
      "category": "Privacidade",
      "description": "Coloca a telemetria no mínimo permitido pela edição, desativa o serviço DiagTrack e as tarefas agendadas de coleta (Compatibility Appraiser, CEIP).",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection",
          "name": "AllowTelemetry",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection",
          "name": "DoNotShowFeedbackNotifications",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Siuf\\Rules",
          "name": "NumberOfSIUFInPeriod",
          "type": "DWord",
          "value": 0
        }
      ],
      "services": [
        {
          "name": "DiagTrack",
          "startup": "Disabled"
        }
      ],
      "tasks": [
        {
          "path": "\\Microsoft\\Windows\\Application Experience\\",
          "name": "Microsoft Compatibility Appraiser"
        },
        {
          "path": "\\Microsoft\\Windows\\Application Experience\\",
          "name": "ProgramDataUpdater"
        },
        {
          "path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\",
          "name": "Consolidator"
        },
        {
          "path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\",
          "name": "UsbCeip"
        },
        {
          "path": "\\Microsoft\\Windows\\Feedback\\Siuf\\",
          "name": "DmClient"
        }
      ]
    },
    {
      "id": "advertising-id",
      "name": "Desativar ID de publicidade",
      "category": "Privacidade",
      "description": "Impede que apps usem um identificador para anúncios personalizados.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\AdvertisingInfo",
          "name": "Enabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "activity-history",
      "name": "Desativar histórico de atividades",
      "category": "Privacidade",
      "description": "Para de registrar e enviar o histórico de apps e arquivos abertos (Linha do Tempo).",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "EnableActivityFeed",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "PublishUserActivities",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "UploadUserActivities",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "suggestions",
      "name": "Desativar sugestões e apps instalados automaticamente",
      "category": "Privacidade",
      "description": "Remove dicas, anúncios no Menu Iniciar e a instalação silenciosa de apps patrocinados.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SilentInstalledAppsEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SystemPaneSuggestionsEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SoftLandingEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SubscribedContent-338388Enabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SubscribedContent-338389Enabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SubscribedContent-353694Enabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "bing-search",
      "name": "Remover Bing da pesquisa do Menu Iniciar",
      "category": "Privacidade",
      "description": "A pesquisa do Iniciar passa a buscar só no PC: fica mais rápida e não envia o que você digita para a web.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Search",
          "name": "BingSearchEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Policies\\Microsoft\\Windows\\Explorer",
          "name": "DisableSearchBoxSuggestions",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "copilot-off",
      "name": "Desativar Copilot",
      "category": "Privacidade",
      "description": "Esconde o botão e desativa o Copilot do Windows via política.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Policies\\Microsoft\\Windows\\WindowsCopilot",
          "name": "TurnOffWindowsCopilot",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "ShowCopilotButton",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "recall-off",
      "name": "Desativar Recall (capturas de tela da IA)",
      "category": "Privacidade",
      "description": "Impede que o Windows salve capturas periódicas da tela para o Recall (PCs Copilot+).",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI",
          "name": "DisableAIDataAnalysis",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "widgets-off",
      "name": "Desativar Widgets / Notícias",
      "category": "Interface",
      "description": "Remove o painel de Widgets e notícias, que mantém processos do Edge WebView rodando.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Dsh",
          "name": "AllowNewsAndInterests",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "transparency-off",
      "name": "Desativar efeitos de transparência",
      "category": "Interface",
      "description": "Desliga o efeito acrílico/transparente. Alivia a GPU integrada em PCs mais fracos.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
          "name": "EnableTransparency",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "menu-delay",
      "name": "Menus mais rápidos",
      "category": "Interface",
      "description": "Zera o atraso ao abrir submenus (padrão do Windows: 400 ms).",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "MenuShowDelay",
          "type": "String",
          "value": "0"
        }
      ]
    },
    {
      "id": "file-extensions",
      "name": "Mostrar extensões de arquivos",
      "category": "Interface",
      "description": "Mostra .exe, .pdf etc. no Explorer. Ajuda a identificar arquivos maliciosos disfarçados.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "HideFileExt",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "classic-context-menu",
      "name": "Menu de contexto clássico (Windows 11)",
      "category": "Interface",
      "description": "Volta o menu do botão direito completo, sem precisar clicar em 'Mostrar mais opções'. Requer reiniciar o Explorer.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Classes\\CLSID\\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\\InprocServer32",
          "name": "",
          "type": "String",
          "value": ""
        }
      ]
    },
    {
      "id": "delivery-optimization",
      "name": "Atualizações sem compartilhamento P2P",
      "category": "Rede",
      "description": "Impede que o Windows Update use sua internet para enviar atualizações a outros PCs.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DeliveryOptimization",
          "name": "DODownloadMode",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "network-throttling",
      "name": "Remover limitação de rede multimídia",
      "category": "Rede",
      "description": "Desliga o limitador de pacotes que o Windows aplica enquanto toca mídia. Pode reduzir ping em jogos online.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile",
          "name": "NetworkThrottlingIndex",
          "type": "DWord",
          "value": 4294967295
        }
      ]
    },
    {
      "id": "game-mode",
      "name": "Ativar o Modo de Jogo do Windows",
      "category": "Jogos",
      "description": "Quando um jogo está aberto, o Windows pausa atualizações e tarefas de fundo e prioriza o jogo.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\GameBar",
          "name": "AutoGameModeEnabled",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\GameBar",
          "name": "AllowAutoGameMode",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "sticky-keys",
      "name": "Desativar atalho das Teclas de Aderência",
      "category": "Jogos",
      "description": "Evita que apertar Shift 5 vezes durante o jogo abra a janela das Teclas de Aderência e tire você da partida.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Accessibility\\StickyKeys",
          "name": "Flags",
          "type": "String",
          "value": "506"
        },
        {
          "path": "HKCU\\Control Panel\\Accessibility\\ToggleKeys",
          "name": "Flags",
          "type": "String",
          "value": "58"
        },
        {
          "path": "HKCU\\Control Panel\\Accessibility\\Keyboard Response",
          "name": "Flags",
          "type": "String",
          "value": "122"
        }
      ]
    },
    {
      "id": "windowed-optimizations",
      "name": "Otimizações para jogos em janela (Windows 11)",
      "category": "Jogos",
      "description": "Faz jogos em janela ou sem bordas usarem o modo de apresentação moderno, com menos latência e suporte a VRR. Só tem efeito no Windows 11.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\DirectX\\UserGpuPreferences",
          "name": "DirectXUserGlobalSettings",
          "type": "String",
          "value": "SwapEffectUpgradeEnable=1;"
        }
      ]
    },
    {
      "id": "power-throttling-off",
      "name": "Desativar limitação de energia dos processos",
      "category": "Desempenho",
      "description": "Impede que o Windows reduza a CPU de programas em segundo plano (Power Throttling). Bom para desktops; em notebooks gasta mais bateria.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Power\\PowerThrottling",
          "name": "PowerThrottlingOff",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "edge-background",
      "name": "Impedir o Edge de rodar em segundo plano",
      "category": "Desempenho",
      "description": "Desliga o 'Aumento de inicialização' e o modo em segundo plano do Edge, que mantêm processos abertos mesmo com o navegador fechado. O Edge pode mostrar 'gerenciado pela organização'.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge",
          "name": "StartupBoostEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge",
          "name": "BackgroundModeEnabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "storage-sense",
      "name": "Ativar o Sensor de Armazenamento",
      "category": "Sistema",
      "description": "O Windows passa a apagar sozinho arquivos temporários uma vez por mês e quando o disco fica cheio.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\StorageSense\\Parameters\\StoragePolicy",
          "name": "01",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\StorageSense\\Parameters\\StoragePolicy",
          "name": "04",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\StorageSense\\Parameters\\StoragePolicy",
          "name": "2048",
          "type": "DWord",
          "value": 30
        }
      ]
    },
    {
      "id": "end-task-taskbar",
      "name": "'Finalizar tarefa' no botão direito da barra de tarefas",
      "category": "Interface",
      "description": "Fecha na hora um programa travado clicando com o botão direito nele na barra de tarefas. Só no Windows 11.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced\\TaskbarDeveloperSettings",
          "name": "TaskbarEndTask",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "setup-nags",
      "name": "Parar com 'Vamos concluir a configuração'",
      "category": "Privacidade",
      "description": "Remove a tela que aparece de tempos em tempos oferecendo OneDrive, Microsoft 365 e conta Microsoft.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\UserProfileEngagement",
          "name": "ScoobeSystemSettingEnabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "lockscreen-ads",
      "name": "Remover dicas e anúncios da tela de bloqueio",
      "category": "Privacidade",
      "description": "Tira os textos de 'curiosidades', dicas e propagandas que aparecem na tela de bloqueio e nas notificações.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "RotatingLockScreenOverlayEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SubscribedContent-338387Enabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager",
          "name": "SubscribedContent-310093Enabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "location-off",
      "name": "Desativar a localização do Windows",
      "category": "Privacidade",
      "description": "Nenhum app poderá usar sua localização. Mapas, clima automático e 'Encontrar meu dispositivo' deixam de funcionar.",
      "impact": "Baixo",
      "risk": "Médio",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\LocationAndSensors",
          "name": "DisableLocation",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "timer-global",
      "name": "Timer do Windows preciso para jogos",
      "category": "Jogos",
      "description": "No Windows 11 a precisão do timer pedida por um jogo deixou de valer para o sistema todo. Este ajuste (GlobalTimerResolutionRequests) volta o comportamento antigo: o timer de 0,5 a 1 ms pedido pelo jogo vale de verdade, o que deixa o tempo entre quadros mais estável. No Windows 10 não muda nada. Não mexe no HPET nem no bcdedit.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel",
          "name": "GlobalTimerResolutionRequests",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "cpu-foreground",
      "name": "Processador favorece o jogo aberto",
      "category": "Jogos",
      "description": "Muda a divisão de tempo do processador (Win32PrioritySeparation = 0x26): a janela em primeiro plano, o jogo, recebe fatias de tempo maiores que os programas de fundo. Vale na hora.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\PriorityControl",
          "name": "Win32PrioritySeparation",
          "type": "DWord",
          "value": 38
        }
      ]
    },
    {
      "id": "visual-performance",
      "name": "Efeitos visuais em desempenho",
      "category": "Interface",
      "description": "O mesmo que \"Ajustar para obter um melhor desempenho\" nas Opções de desempenho do Windows (sem animações e sombras de menus, janelas e listas), mas mantendo as fontes suaves. Vale depois de sair e entrar na conta.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "UserPreferencesMask",
          "type": "Binary",
          "value": "kBIDgBAAAAA="
        },
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "FontSmoothing",
          "type": "String",
          "value": "2"
        }
      ]
    },
    {
      "id": "background-apps-all",
      "name": "Apps da Store parados em segundo plano (todas as contas)",
      "category": "Desempenho",
      "description": "No Windows 11 23H2 e mais novo o botão geral de \"apps em segundo plano\" sumiu. Esta política (LetAppsRunInBackground) faz os apps da Store não rodarem escondidos em nenhuma conta. Programas comuns (.exe), Discord e Steam não são afetados. Apps como Phone Link e Email só atualizam quando abertos.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppPrivacy",
          "name": "LetAppsRunInBackground",
          "type": "DWord",
          "value": 2
        }
      ]
    },
    {
      "id": "vbs-off",
      "name": "Desativar Integridade de Memória (VBS/HVCI)",
      "category": "Cuidado",
      "description": "A própria Microsoft recomenda desligar para quem prioriza jogos: pode render de 5% a 15% de FPS em alguns títulos. Em troca, o PC perde uma camada de proteção contra drivers maliciosos. O Vanguard (Valorant, LoL) e o FACEIT podem exigir VBS ligado: se você joga esses, veja a página Compatibilidade antes.",
      "impact": "Alto",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\DeviceGuard\\Scenarios\\HypervisorEnforcedCodeIntegrity",
          "name": "Enabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\DeviceGuard",
          "name": "EnableVirtualizationBasedSecurity",
          "type": "DWord",
          "value": 0
        }
      ],
      "silences": [],
      "danger": "O PC perde uma proteção contra drivers e programas maliciosos que tentam atacar o núcleo do Windows.",
      "anticheat": "O Vanguard (Valorant, LoL) e o FACEIT podem exigir a Integridade de Memória/VBS ligada para deixar você jogar."
    },
    {
      "id": "ntfs-last-access",
      "name": "Não registrar 'último acesso' dos arquivos",
      "category": "Desempenho",
      "description": "Evita uma gravação extra no disco toda vez que um arquivo é lido. Usado no AtlasOS e ReviOS. Ganho pequeno, mais perceptível em HD.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": true,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\FileSystem",
          "name": "NtfsDisableLastAccessUpdate",
          "type": "DWord",
          "value": 2147483649
        }
      ]
    },
    {
      "id": "autoplay-off",
      "name": "Desativar a Reprodução Automática (AutoPlay)",
      "category": "Sistema",
      "description": "Pendrives e discos não abrem nem executam nada sozinhos ao conectar. Evita janelas chatas e um caminho comum de vírus.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\AutoplayHandlers",
          "name": "DisableAutoplay",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "search-highlights",
      "name": "Remover destaques da pesquisa",
      "category": "Privacidade",
      "description": "Tira as imagens e 'curiosidades do dia' da caixa de pesquisa, que carregam conteúdo da internet.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado",
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\SearchSettings",
          "name": "IsDynamicSearchBoxEnabled",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "phone-link-off",
      "name": "Desativar o Vincular ao Celular",
      "category": "Privacidade",
      "description": "Impede a integração com o celular (Phone Link), que roda em segundo plano. Não use se você recebe mensagens/ligações do celular no PC.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "EnableMmx",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "wu-no-drivers",
      "name": "Não instalar drivers pelo Windows Update",
      "category": "Sistema",
      "description": "Impede que o Windows Update troque o driver da placa de vídeo que você instalou pelo site da NVIDIA/AMD por uma versão mais antiga. Atualizações de segurança continuam normais.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate",
          "name": "ExcludeWUDriversInQualityUpdate",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "reserved-storage-off",
      "name": "Desativar o armazenamento reservado",
      "category": "Sistema",
      "description": "Libera cerca de 7 GB que o Windows reserva para atualizações. Em discos quase cheios, as atualizações ainda funcionam, só usam o espaço livre.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "special": "reserved-storage"
    },
    {
      "id": "verbose-status",
      "name": "Mostrar detalhes ao ligar e desligar",
      "category": "Interface",
      "description": "Mostra o que o Windows está fazendo ('Parando serviços...') em vez de só 'Aguarde'. Ajuda a descobrir o que trava o desligamento.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System",
          "name": "VerboseStatus",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "full-path-title",
      "name": "Caminho completo na barra do Explorer",
      "category": "Interface",
      "description": "Mostra o caminho inteiro da pasta (ex.: D:\\Jogos\\Steam) no título das janelas do Explorer.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\CabinetState",
          "name": "FullPath",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "fast-shutdown",
      "name": "Desligar e reiniciar mais rápido",
      "category": "Desempenho",
      "description": "Reduz de 5 para 2 segundos o tempo que o Windows espera programas travados fecharem ao desligar ou reiniciar. Programas que respondem normalmente continuam salvando tudo.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "WaitToKillAppTimeout",
          "type": "String",
          "value": "2000"
        },
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "HungAppTimeout",
          "type": "String",
          "value": "2000"
        }
      ]
    },
    {
      "id": "min-animate-off",
      "name": "Desativar animação de minimizar e maximizar",
      "category": "Interface",
      "description": "As janelas abrem, minimizam e maximizam na hora, sem a animação de zoom. Deixa a sensação de resposta mais rápida em PCs mais fracos.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Desktop\\WindowMetrics",
          "name": "MinAnimate",
          "type": "String",
          "value": "0"
        }
      ]
    },
    {
      "id": "filter-keys",
      "name": "Desativar atalhos de Teclas de Filtragem e Alternância",
      "category": "Jogos",
      "description": "Impede que segurar Shift direito ou Num Lock por alguns segundos abra a janela das Teclas de Filtragem/Alternância no meio do jogo.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Accessibility\\Keyboard Response",
          "name": "Flags",
          "type": "String",
          "value": "122"
        },
        {
          "path": "HKCU\\Control Panel\\Accessibility\\ToggleKeys",
          "name": "Flags",
          "type": "String",
          "value": "58"
        }
      ]
    },
    {
      "id": "usb-power",
      "name": "Desligar a economia de energia do USB e do PCIe",
      "category": "Jogos",
      "description": "Desliga a suspensão seletiva do USB, o gerenciamento de energia do link PCIe e o 'permitir que o computador desligue este dispositivo' do mouse, teclado e hubs USB. Evita o mouse 'sumir' por um instante e corta atrasos ao acordar o dispositivo.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\USB",
          "name": "DisableSelectiveSuspend",
          "type": "DWord",
          "value": 1
        }
      ],
      "special": "usb-power"
    },
    {
      "id": "keyboard-fast",
      "name": "Teclado com o menor atraso de repetição",
      "category": "Jogos",
      "description": "Coloca o atraso antes de repetir a tecla no mínimo e a velocidade de repetição no máximo. Vale depois de sair e entrar na conta.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\Control Panel\\Keyboard",
          "name": "KeyboardDelay",
          "type": "String",
          "value": "0"
        },
        {
          "path": "HKCU\\Control Panel\\Keyboard",
          "name": "KeyboardSpeed",
          "type": "String",
          "value": "31"
        }
      ]
    },
    {
      "id": "overlays-off",
      "name": "Desligar overlays do Windows em todos os jogos",
      "category": "Jogos",
      "description": "Desliga a Xbox Game Bar (o atalho Win+G), o painel de início dela e a camada de \"otimizações de tela cheia\" do Windows em todos os jogos. Os jogos em tela cheia passam a usar tela cheia exclusiva de verdade, com menos input lag em DirectX 9/11.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_FSEBehaviorMode",
          "type": "DWord",
          "value": 2
        },
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_FSEBehavior",
          "type": "DWord",
          "value": 2
        },
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_HonorUserFSEBehaviorMode",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_DXGIHonorFSEWindowsCompatible",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKCU\\System\\GameConfigStore",
          "name": "GameDVR_EFSEFeatureFlags",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\GameBar",
          "name": "UseNexusForGameBarEnabled",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\GameBar",
          "name": "ShowStartupPanel",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "nv-telemetry",
      "name": "Desligar a telemetria da NVIDIA",
      "category": "Privacidade",
      "description": "Para o driver e o painel da NVIDIA de enviarem dados de uso. Não muda nada no desempenho do driver. Só tem efeito com placa NVIDIA.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "gamer"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\NVIDIA Corporation\\NvControlPanel2\\Client",
          "name": "OptInOrOutPreference",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\NVIDIA Corporation\\Global\\FTS",
          "name": "EnableRID44231",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\NVIDIA Corporation\\Global\\FTS",
          "name": "EnableRID64640",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\NVIDIA Corporation\\Global\\FTS",
          "name": "EnableRID66610",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\nvlddmkm\\Global\\Startup",
          "name": "SendTelemetryData",
          "type": "DWord",
          "value": 0
        }
      ],
      "services": [
        {
          "name": "NvTelemetryContainer",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "show-hidden",
      "name": "Mostrar arquivos e pastas ocultos",
      "category": "Interface",
      "description": "Exibe no Explorer arquivos ocultos, como a pasta AppData. Útil para encontrar saves de jogos e configurações.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "Hidden",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "explorer-this-pc",
      "name": "Abrir o Explorer em Este Computador",
      "category": "Interface",
      "description": "O Explorer abre direto na lista de discos em vez de Acesso Rápido / Início.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "LaunchTo",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "cortana-off",
      "name": "Desativar a Cortana",
      "category": "Privacidade",
      "description": "Desliga a assistente Cortana na pesquisa do Windows. Ela fica rodando em segundo plano mesmo sem uso.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [
        "recomendado"
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search",
          "name": "AllowCortana",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "taskview-button-off",
      "name": "Esconder o botão Visão de Tarefas",
      "category": "Interface",
      "description": "Remove o botão de Visão de Tarefas da barra de tarefas. O atalho Win+Tab continua funcionando.",
      "impact": "Baixo",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "ShowTaskViewButton",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "defender-off",
      "name": "Desativar o Microsoft Defender (proteção em tempo real)",
      "category": "Cuidado",
      "description": "Para de escanear cada arquivo aberto, o que reduz uso de disco e CPU ao instalar jogos ou compilar. Antes, desligue a Proteção contra Adulteração em Segurança do Windows, senão o Windows bloqueia a mudança (o Astra avisa e abre a tela certa).",
      "impact": "Médio",
      "risk": "Alto",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
          "name": "DisableRealtimeMonitoring",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
          "name": "DisableBehaviorMonitoring",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
          "name": "DisableOnAccessProtection",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
          "name": "DisableScanOnRealtimeEnable",
          "type": "DWord",
          "value": 1
        }
      ],
      "special": "defender-realtime",
      "precheck": "tamper",
      "silences": [
        "fix-defender-policy"
      ],
      "danger": "O PC fica sem antivírus. Qualquer arquivo baixado pode infectar o sistema. Só faça se usar outro antivírus ou souber exatamente o que baixa."
    },
    {
      "id": "firewall-off",
      "name": "Desligar o Firewall do Windows",
      "category": "Cuidado",
      "description": "Desliga o firewall nas redes privada, pública e de domínio. Pode resolver problemas de jogos que hospedam partidas ou programas que não conseguem receber conexões.",
      "impact": "Baixo",
      "risk": "Alto",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\DomainProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\StandardProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\PublicProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 0
        }
      ],
      "silences": [
        "fix-firewall"
      ],
      "danger": "Qualquer aparelho da rede pode tentar se conectar ao seu PC. Nunca use em Wi-Fi público. O ideal é liberar só o programa específico no firewall."
    },
    {
      "id": "smartscreen-off",
      "name": "Desligar o SmartScreen",
      "category": "Cuidado",
      "description": "Para de checar programas e downloads na base da Microsoft antes de abrir. Remove o aviso \"O Windows protegeu o computador\".",
      "impact": "Baixo",
      "risk": "Alto",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "EnableSmartScreen",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer",
          "name": "SmartScreenEnabled",
          "type": "String",
          "value": "Off"
        }
      ],
      "silences": [
        "fix-smartscreen"
      ],
      "danger": "Programas falsos e instaladores com vírus deixam de ser bloqueados ao abrir."
    },
    {
      "id": "uac-silent",
      "name": "UAC sem avisos para administradores",
      "category": "Cuidado",
      "description": "Programas que pedem permissão de administrador abrem direto, sem a tela escura de confirmação. O UAC continua ligado, então os apps da Store seguem funcionando.",
      "impact": "Baixo",
      "risk": "Alto",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System",
          "name": "ConsentPromptBehaviorAdmin",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System",
          "name": "PromptOnSecureDesktop",
          "type": "DWord",
          "value": 0
        }
      ],
      "danger": "Qualquer programa pode ganhar acesso total ao sistema sem você perceber."
    },
    {
      "id": "spectre-off",
      "name": "Desligar as proteções Spectre e Meltdown",
      "category": "Cuidado",
      "description": "Remove as correções de segurança do processador. Em CPUs Intel antigas (até a 9ª geração) pode render alguns por cento de desempenho. Em Ryzen e CPUs novas o ganho é praticamente zero.",
      "impact": "Baixo",
      "risk": "Alto",
      "reboot": true,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "FeatureSettingsOverride",
          "type": "DWord",
          "value": 3
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "FeatureSettingsOverrideMask",
          "type": "DWord",
          "value": 3
        }
      ],
      "silences": [
        "fix-spectre"
      ],
      "danger": "Sites e programas maliciosos podem ler dados da memória de outros programas, como senhas."
    },
    {
      "id": "wu-auto-off",
      "name": "Atualizações automáticas do Windows",
      "category": "Cuidado",
      "description": "O Windows Update está ligado: ele baixa e instala as correções sozinho, que é o recomendado. Ligue o interruptor abaixo só se quiser que ele pare de atualizar sozinho — você ainda poderá atualizar quando quiser em Configurações > Windows Update.",
      "impact": "Baixo",
      "risk": "Alto",
      "reboot": false,
      "presets": [],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate\\AU",
          "name": "NoAutoUpdate",
          "type": "DWord",
          "value": 1
        }
      ],
      "silences": [
        "fix-windows-update"
      ],
      "danger": "Se desligar as atualizações automáticas, as correções de segurança param de chegar. Se fizer isso, lembre de atualizar manualmente pelo menos uma vez por mês."
    },
    {
      "id": "fix-uac",
      "name": "Reativar o Controle de Conta de Usuário (UAC)",
      "category": "Correções",
      "description": "Volta o UAC ao padrão do Windows.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Controle de Conta de Usuário (UAC) desligado",
        "reason": "Com o UAC desligado, qualquer programa roda como administrador sem pedir permissão. Isso não deixa o PC mais rápido e facilita muito a ação de vírus. Também quebra alguns apps da Store.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System",
            "name": "EnableLUA",
            "equals": 0
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System",
          "name": "EnableLUA",
          "type": "DWord",
          "value": 1
        }
      ]
    },
    {
      "id": "fix-windows-update",
      "name": "Reativar o Windows Update",
      "category": "Correções",
      "description": "Volta os serviços do Windows Update ao padrão e remove políticas que bloqueiam atualizações.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Windows Update desativado",
        "reason": "Algum otimizador ou script desligou as atualizações. Sem elas, o PC fica sem correções de segurança e sem drivers novos. Para controlar quando atualizar, o certo é pausar, não desativar.",
        "detect": [
          {
            "type": "service",
            "name": "wuauserv",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "UsoSvc",
            "startup": "Disabled"
          },
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate\\AU",
            "name": "NoAutoUpdate",
            "equals": 1
          },
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate",
            "name": "DisableWindowsUpdateAccess",
            "equals": 1
          }
        ]
      },
      "services": [
        {
          "name": "wuauserv",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "UsoSvc",
          "startup": "AutomaticDelayed",
          "onlyIfDisabled": true
        },
        {
          "name": "BITS",
          "startup": "Manual",
          "onlyIfDisabled": true
        }
      ],
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate\\AU",
          "name": "NoAutoUpdate",
          "delete": true
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate",
          "name": "DisableWindowsUpdateAccess",
          "delete": true
        }
      ]
    },
    {
      "id": "fix-defender-policy",
      "name": "Remover o bloqueio do Microsoft Defender",
      "category": "Correções",
      "description": "Remove as políticas que desligam o Defender.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Microsoft Defender desligado por política",
        "reason": "Há uma política no registro forçando o Defender a ficar desligado. Se você não tem outro antivírus, o PC está sem proteção.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender",
            "name": "DisableAntiSpyware",
            "equals": 1
          },
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
            "name": "DisableRealtimeMonitoring",
            "equals": 1
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender",
          "name": "DisableAntiSpyware",
          "delete": true
        },
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender\\Real-Time Protection",
          "name": "DisableRealtimeMonitoring",
          "delete": true
        }
      ]
    },
    {
      "id": "fix-firewall",
      "name": "Religar o Firewall do Windows",
      "category": "Correções",
      "description": "Liga o firewall nos perfis privado, público e de domínio.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Firewall do Windows desligado",
        "reason": "O firewall bloqueia conexões de entrada não autorizadas. Desligá-lo não melhora o ping nem o desempenho e deixa o PC exposto na rede.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\StandardProfile",
            "name": "EnableFirewall",
            "equals": 0
          },
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\PublicProfile",
            "name": "EnableFirewall",
            "equals": 0
          },
          {
            "type": "service",
            "name": "mpssvc",
            "startup": "Disabled"
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\StandardProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\PublicProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 1
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Services\\SharedAccess\\Parameters\\FirewallPolicy\\DomainProfile",
          "name": "EnableFirewall",
          "type": "DWord",
          "value": 1
        }
      ],
      "services": [
        {
          "name": "mpssvc",
          "startup": "Automatic",
          "onlyIfDisabled": true
        }
      ]
    },
    {
      "id": "fix-smartscreen",
      "name": "Reativar o SmartScreen",
      "category": "Correções",
      "description": "Volta a verificação de downloads e programas desconhecidos.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "media",
        "title": "SmartScreen desligado",
        "reason": "O SmartScreen avisa antes de abrir programas baixados que são conhecidos por serem maliciosos. Não pesa no desempenho.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
            "name": "EnableSmartScreen",
            "equals": 0
          },
          {
            "type": "reg",
            "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer",
            "name": "SmartScreenEnabled",
            "equals": "Off"
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System",
          "name": "EnableSmartScreen",
          "delete": true
        },
        {
          "path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer",
          "name": "SmartScreenEnabled",
          "type": "String",
          "value": "Warn"
        }
      ]
    },
    {
      "id": "fix-pagefile",
      "name": "Reativar o arquivo de paginação",
      "category": "Correções",
      "description": "Volta o arquivo de paginação para 'gerenciado pelo sistema'.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Arquivo de paginação desativado",
        "reason": "Desativar o pagefile é uma dica antiga que não deixa o PC mais rápido. Quando a RAM enche, jogos e programas fecham sozinhos com erro de memória, e o Windows não consegue gravar informações de tela azul.",
        "detect": [
          {
            "type": "regEmpty",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
            "name": "PagingFiles"
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "PagingFiles",
          "type": "MultiString",
          "value": [
            "?:\\pagefile.sys"
          ]
        }
      ]
    },
    {
      "id": "fix-bcd-timers",
      "name": "Restaurar os timers do sistema",
      "category": "Correções",
      "description": "Remove alterações de HPET e dynamic tick feitas pelo bcdedit.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "media",
        "title": "Timers do sistema alterados (HPET / dynamic tick)",
        "reason": "Forçar useplatformclock (HPET) ou mexer no dynamic tick é uma 'otimização' comum em vídeos, mas nos processadores atuais costuma aumentar a latência e causar travadinhas em jogos.",
        "detect": [
          {
            "type": "special",
            "id": "bcd-timers"
          }
        ]
      },
      "special": "bcd-timers"
    },
    {
      "id": "fix-spectre",
      "name": "Reativar proteções Spectre/Meltdown",
      "category": "Correções",
      "description": "Remove o override que desliga as mitigações de segurança do processador.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "media",
        "title": "Proteções do processador (Spectre/Meltdown) desligadas",
        "reason": "Desligar essas proteções dá um ganho mínimo em CPUs modernas e deixa o PC vulnerável a ataques que leem a memória de outros programas, inclusive pelo navegador.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
            "name": "FeatureSettingsOverride",
            "equals": 3
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "FeatureSettingsOverride",
          "delete": true
        },
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "FeatureSettingsOverrideMask",
          "delete": true
        }
      ]
    },
    {
      "id": "fix-large-cache",
      "name": "Desativar o cache de sistema grande",
      "category": "Correções",
      "description": "Volta o LargeSystemCache ao padrão de computadores pessoais.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "baixa",
        "title": "Cache de sistema grande ativado",
        "reason": "LargeSystemCache é uma configuração para servidores de arquivos. Em PCs pessoais, ela tira memória dos programas e jogos.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
            "name": "LargeSystemCache",
            "equals": 1
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "LargeSystemCache",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "fix-tcp-autotuning",
      "name": "Reativar o ajuste automático do TCP",
      "category": "Correções",
      "description": "Volta o Receive Window Auto-Tuning para 'normal'.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "media",
        "title": "Ajuste automático do TCP desligado",
        "reason": "Muitos guias de 'diminuir ping' mandam desligar isso, mas o efeito real é derrubar a velocidade de download e não melhora o ping.",
        "detect": [
          {
            "type": "special",
            "id": "tcp-autotuning"
          }
        ]
      },
      "special": "tcp-autotuning"
    },
    {
      "id": "fix-search-disabled",
      "name": "Reativar o serviço de Pesquisa do Windows",
      "category": "Correções",
      "description": "Coloca o Windows Search de volta em automático (atraso).",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "baixa",
        "title": "Serviço de Pesquisa do Windows desativado",
        "reason": "Com o serviço desativado, a pesquisa do Menu Iniciar, do Explorer e do Outlook fica muito lenta ou para de achar arquivos. Para economizar recursos, o certo é deixar em Manual.",
        "detect": [
          {
            "type": "service",
            "name": "WSearch",
            "startup": "Disabled"
          }
        ]
      },
      "services": [
        {
          "name": "WSearch",
          "startup": "AutomaticDelayed",
          "onlyIfDisabled": true
        }
      ]
    },
    {
      "id": "fix-essential-services",
      "name": "Reativar serviços essenciais do Windows",
      "category": "Correções",
      "description": "Volta ao padrão apenas os serviços essenciais que estiverem desativados.",
      "impact": "Alto",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "alta",
        "title": "Serviços essenciais do Windows desativados",
        "reason": "Listas de 'serviços inúteis' na internet costumam incluir serviços necessários (áudio, rede, impressão, Store, horário, fontes). Desativá-los causa som mudo, rede instável, apps que não abrem e erros estranhos.",
        "detect": [
          {
            "type": "service",
            "name": "Audiosrv",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "AudioEndpointBuilder",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "Dhcp",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "Dnscache",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "EventLog",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "Themes",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "BFE",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "CryptSvc",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "Winmgmt",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "LanmanWorkstation",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "nsi",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "Spooler",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "FontCache",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "W32Time",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "StorSvc",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "AppXSvc",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "ClipSVC",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "InstallService",
            "startup": "Disabled"
          },
          {
            "type": "service",
            "name": "wlidsvc",
            "startup": "Disabled"
          }
        ]
      },
      "services": [
        {
          "name": "Audiosrv",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "AudioEndpointBuilder",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "Dhcp",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "Dnscache",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "EventLog",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "Themes",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "BFE",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "CryptSvc",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "Winmgmt",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "LanmanWorkstation",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "nsi",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "Spooler",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "FontCache",
          "startup": "Automatic",
          "onlyIfDisabled": true
        },
        {
          "name": "W32Time",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "StorSvc",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "AppXSvc",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "ClipSVC",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "InstallService",
          "startup": "Manual",
          "onlyIfDisabled": true
        },
        {
          "name": "wlidsvc",
          "startup": "Manual",
          "onlyIfDisabled": true
        }
      ]
    },
    {
      "id": "fix-prefetch",
      "name": "Reativar o Prefetch",
      "category": "Correções",
      "description": "Volta o Prefetcher ao padrão.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "baixa",
        "title": "Prefetch desativado",
        "reason": "O Prefetch ajuda o Windows e os programas a abrirem mais rápido, inclusive em SSD. Desligá-lo não traz ganho.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management\\PrefetchParameters",
            "name": "EnablePrefetcher",
            "equals": 0
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management\\PrefetchParameters",
          "name": "EnablePrefetcher",
          "type": "DWord",
          "value": 3
        }
      ]
    },
    {
      "id": "fix-clear-pagefile",
      "name": "Desligar a limpeza do pagefile ao desligar",
      "category": "Correções",
      "description": "Volta ClearPageFileAtShutdown ao padrão.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": false,
      "presets": [],
      "fix": {
        "severity": "baixa",
        "title": "Limpeza do pagefile no desligamento ativada",
        "reason": "Faz o Windows apagar o arquivo de paginação a cada desligamento, o que pode deixar o desligar vários minutos mais lento. Só faz sentido em ambientes de alta segurança.",
        "detect": [
          {
            "type": "reg",
            "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
            "name": "ClearPageFileAtShutdown",
            "equals": 1
          }
        ]
      },
      "registry": [
        {
          "path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management",
          "name": "ClearPageFileAtShutdown",
          "type": "DWord",
          "value": 0
        }
      ]
    },
    {
      "id": "fix-memory-compression",
      "name": "Reativar a compressão de memória",
      "category": "Correções",
      "description": "Liga de novo a compressão de memória do Windows.",
      "impact": "Médio",
      "risk": "Baixo",
      "reboot": true,
      "presets": [],
      "fix": {
        "severity": "baixa",
        "title": "Compressão de memória desligada",
        "reason": "A compressão de memória permite manter mais coisas na RAM sem usar o disco. Desligá-la faz o Windows usar mais o pagefile, o que é mais lento.",
        "detect": [
          {
            "type": "special",
            "id": "memory-compression"
          }
        ]
      },
      "special": "memory-compression"
    },
    {
      "id": "ext-telemetry",
      "name": "Telemetria e coleta de dados no mínimo absoluto",
      "category": "Extremo",
      "description": "Desliga os serviços de coleta (DiagTrack, dmwappushservice, coletor de diagnóstico) e as tarefas agendadas que enviam dados e rodam avaliações em segundo plano.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "Nada que você use no dia a dia.",
      "services": [
        {
          "name": "DiagTrack",
          "startup": "Disabled"
        },
        {
          "name": "dmwappushservice",
          "startup": "Disabled"
        },
        {
          "name": "diagnosticshub.standardcollector.service",
          "startup": "Disabled"
        }
      ],
      "tasks": [
        {
          "path": "\\Microsoft\\Windows\\Application Experience\\",
          "name": "Microsoft Compatibility Appraiser"
        },
        {
          "path": "\\Microsoft\\Windows\\Application Experience\\",
          "name": "ProgramDataUpdater"
        },
        {
          "path": "\\Microsoft\\Windows\\Application Experience\\",
          "name": "StartupAppTask"
        },
        {
          "path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\",
          "name": "Consolidator"
        },
        {
          "path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\",
          "name": "UsbCeip"
        },
        {
          "path": "\\Microsoft\\Windows\\Autochk\\",
          "name": "Proxy"
        },
        {
          "path": "\\Microsoft\\Windows\\DiskDiagnostic\\",
          "name": "Microsoft-Windows-DiskDiagnosticDataCollector"
        },
        {
          "path": "\\Microsoft\\Windows\\Feedback\\Siuf\\",
          "name": "DmClient"
        },
        {
          "path": "\\Microsoft\\Windows\\Feedback\\Siuf\\",
          "name": "DmClientOnScenarioDownload"
        },
        {
          "path": "\\Microsoft\\Windows\\Windows Error Reporting\\",
          "name": "QueueReporting"
        },
        {
          "path": "\\Microsoft\\Windows\\Maps\\",
          "name": "MapsUpdateTask"
        },
        {
          "path": "\\Microsoft\\Windows\\Maps\\",
          "name": "MapsToastTask"
        },
        {
          "path": "\\Microsoft\\Windows\\CloudExperienceHost\\",
          "name": "CreateObjectTask"
        },
        {
          "path": "\\Microsoft\\Windows\\Maintenance\\",
          "name": "WinSAT"
        }
      ]
    },
    {
      "id": "ext-diag",
      "name": "Diagnóstico e relatórios de erro do Windows",
      "category": "Extremo",
      "description": "Desliga os serviços que monitoram e diagnosticam problemas em segundo plano (Serviço de Política de Diagnóstico, hosts de diagnóstico, Relatório de Erros, Assistente de Compatibilidade).",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "As \"Soluções de problemas\" automáticas do Windows e o envio de relatórios de erro.",
      "services": [
        {
          "name": "DPS",
          "startup": "Disabled"
        },
        {
          "name": "WdiServiceHost",
          "startup": "Disabled"
        },
        {
          "name": "WdiSystemHost",
          "startup": "Disabled"
        },
        {
          "name": "WerSvc",
          "startup": "Disabled"
        },
        {
          "name": "PcaSvc",
          "startup": "Disabled"
        },
        {
          "name": "wercplsupport",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "ext-search",
      "name": "Indexação da pesquisa desligada",
      "category": "Extremo",
      "description": "Para o serviço Windows Search, que lê o disco em segundo plano para montar o índice de pesquisa.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "A pesquisa do Menu Iniciar continua funcionando, mas fica mais lenta para achar arquivos. A busca do Outlook fica lenta.",
      "services": [
        {
          "name": "WSearch",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-sysmain",
      "name": "SysMain (Superfetch) desligado",
      "category": "Extremo",
      "description": "Para o pré-carregamento de programas na RAM. Em SSD e jogando, libera RAM e uso de disco em segundo plano.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "Programas podem demorar um pouco mais para abrir pela primeira vez, principalmente em HD.",
      "services": [
        {
          "name": "SysMain",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-misc",
      "name": "Serviços que quase ninguém usa",
      "category": "Extremo",
      "description": "Desliga serviços de mapas, localização, carteira, telefonia, controle dos pais, cartão inteligente, Fax, roteador AllJoyn, Insider, Work Folders, compartilhamento de mídia do Windows Media Player e rastreamento de links.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "Mapas offline, carteira/pagamentos NFC, controle dos pais, cartão inteligente (smart card), Fax e modo demonstração de loja.",
      "services": [
        {
          "name": "MapsBroker",
          "startup": "Disabled"
        },
        {
          "name": "lfsvc",
          "startup": "Disabled"
        },
        {
          "name": "WalletService",
          "startup": "Disabled"
        },
        {
          "name": "SEMgrSvc",
          "startup": "Disabled"
        },
        {
          "name": "PhoneSvc",
          "startup": "Disabled"
        },
        {
          "name": "WpcMonSvc",
          "startup": "Disabled"
        },
        {
          "name": "SCardSvr",
          "startup": "Disabled"
        },
        {
          "name": "ScDeviceEnum",
          "startup": "Disabled"
        },
        {
          "name": "AJRouter",
          "startup": "Disabled"
        },
        {
          "name": "ALG",
          "startup": "Disabled"
        },
        {
          "name": "NetTcpPortSharing",
          "startup": "Disabled"
        },
        {
          "name": "wisvc",
          "startup": "Disabled"
        },
        {
          "name": "TrkWks",
          "startup": "Disabled"
        },
        {
          "name": "WMPNetworkSvc",
          "startup": "Disabled"
        },
        {
          "name": "workfolderssvc",
          "startup": "Disabled"
        },
        {
          "name": "Fax",
          "startup": "Disabled"
        },
        {
          "name": "RetailDemo",
          "startup": "Disabled"
        },
        {
          "name": "RemoteRegistry",
          "startup": "Disabled"
        },
        {
          "name": "RemoteAccess",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-hotspot",
      "name": "Hotspot e compartilhamento de internet",
      "category": "Extremo",
      "description": "Desliga os serviços de hotspot móvel e compartilhamento de conexão.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "Usar o PC como hotspot Wi-Fi e \"Compartilhamento de Conexão com a Internet\".",
      "services": [
        {
          "name": "icssvc",
          "startup": "Disabled"
        },
        {
          "name": "SharedAccess",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-sensors",
      "name": "Sensores (rotação de tela, luz ambiente)",
      "category": "Extremo",
      "description": "Desliga os serviços de sensores, que só existem para notebooks e tablets.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "Em notebook/tablet: rotação automática da tela e brilho automático. No PC de mesa não muda nada.",
      "services": [
        {
          "name": "SensorService",
          "startup": "Disabled"
        },
        {
          "name": "SensrSvc",
          "startup": "Disabled"
        },
        {
          "name": "SensorDataService",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-edgeupdate",
      "name": "Atualizador do Edge só quando necessário",
      "category": "Extremo",
      "description": "Tira o atualizador do Microsoft Edge da inicialização automática (fica em Manual).",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "O Edge passa a se atualizar só quando você abre ele.",
      "services": [
        {
          "name": "edgeupdate",
          "startup": "Manual"
        },
        {
          "name": "edgeupdatem",
          "startup": "Manual"
        },
        {
          "name": "MicrosoftEdgeElevationService",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "ext-visual",
      "name": "Efeitos visuais no mínimo",
      "category": "Extremo",
      "description": "Desliga animações da barra de tarefas, sombras, seleção translúcida, Aero Peek e o arrastar com conteúdo da janela.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "breaks": "O Windows fica mais \"seco\": sem animações, sombras e prévia das janelas. As fontes continuam suaves. Vale depois de sair e entrar na conta.",
      "registry": [
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\VisualEffects",
          "name": "VisualFXSetting",
          "type": "DWord",
          "value": 3
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "TaskbarAnimations",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "ListviewAlphaSelect",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced",
          "name": "ListviewShadow",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Software\\Microsoft\\Windows\\DWM",
          "name": "EnableAeroPeek",
          "type": "DWord",
          "value": 0
        },
        {
          "path": "HKCU\\Control Panel\\Desktop",
          "name": "DragFullWindows",
          "type": "String",
          "value": "0"
        },
        {
          "path": "HKCU\\Control Panel\\Desktop\\WindowMetrics",
          "name": "MinAnimate",
          "type": "String",
          "value": "0"
        }
      ]
    },
    {
      "id": "ext-xbox",
      "name": "Serviços do Xbox",
      "category": "Extremo",
      "description": "Desliga a autenticação Xbox Live, o salvamento de jogos, a rede Xbox e o serviço de acessórios.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": false,
      "breaks": "App Xbox, Game Pass para PC, conquistas, salvamento na nuvem de jogos da Microsoft e controles/acessórios Xbox sem fio pelo adaptador.",
      "services": [
        {
          "name": "XblAuthManager",
          "startup": "Disabled"
        },
        {
          "name": "XblGameSave",
          "startup": "Disabled"
        },
        {
          "name": "XboxNetApiSvc",
          "startup": "Disabled"
        },
        {
          "name": "XboxGipSvc",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-print",
      "name": "Impressão",
      "category": "Extremo",
      "description": "Desliga o spooler de impressão e as notificações de impressora.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": false,
      "breaks": "Qualquer impressora e o \"Imprimir para PDF\".",
      "services": [
        {
          "name": "Spooler",
          "startup": "Disabled"
        },
        {
          "name": "PrintNotify",
          "startup": "Manual"
        }
      ]
    },
    {
      "id": "ext-bluetooth",
      "name": "Bluetooth",
      "category": "Extremo",
      "description": "Desliga os serviços de Bluetooth.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": false,
      "breaks": "Fones, caixas de som, mouses, teclados e controles Bluetooth.",
      "services": [
        {
          "name": "bthserv",
          "startup": "Disabled"
        },
        {
          "name": "BTAGService",
          "startup": "Disabled"
        },
        {
          "name": "BthAvctpSvc",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-biometric",
      "name": "Biometria (Windows Hello)",
      "category": "Extremo",
      "description": "Desliga o serviço de biometria.",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": false,
      "breaks": "Entrar no Windows com digital ou reconhecimento facial.",
      "services": [
        {
          "name": "WbioSrvc",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-scanner",
      "name": "Scanner e câmeras de importação",
      "category": "Extremo",
      "description": "Desliga o serviço de aquisição de imagens (WIA).",
      "impact": "Médio",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": false,
      "breaks": "Scanners e importar fotos de câmera/celular pelo Windows.",
      "services": [
        {
          "name": "stisvc",
          "startup": "Disabled"
        }
      ]
    },
    {
      "id": "ext-minimo",
      "name": "Mínimo absoluto: só os serviços essenciais iniciam com o Windows",
      "category": "Extremo",
      "description": "Coloca em Manual todo serviço do Windows que inicia sozinho e não está na lista de essenciais (rede, Wi-Fi, som, segurança, vídeo, contas, atualizações de driver de vídeo). Em Manual o serviço não roda à toa, mas o Windows ainda liga ele na hora se algo precisar, então nada quebra de vez. Serviços de programas e drivers (NVIDIA, áudio da placa-mãe, antivírus) não são mexidos.",
      "impact": "Alto",
      "risk": "Médio",
      "reboot": true,
      "presets": [],
      "default": true,
      "special": "svc-minimal",
      "breaks": "Algumas funções podem demorar 1 ou 2 segundos a mais na primeira vez que você usa, porque o serviço liga na hora. Nada fica desligado de vez."
    }
  ]
}
'@
$AstraXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Astra Cleaner Optimizations" Width="1240" Height="800" MinWidth="1020" MinHeight="660"
        WindowStartupLocation="CenterScreen" WindowStyle="None" ResizeMode="CanResize"
        Background="#0B0B0C" Foreground="#ECECEE"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13"
        TextOptions.TextFormattingMode="Display" UseLayoutRounding="True">
  <WindowChrome.WindowChrome>
    <WindowChrome CaptionHeight="52" ResizeBorderThickness="6" GlassFrameThickness="0" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </WindowChrome.WindowChrome>

  <Window.Resources>
    <SolidColorBrush x:Key="Muted" Color="#8A8A93"/>
    <SolidColorBrush x:Key="Faint" Color="#55555C"/>
    <SolidColorBrush x:Key="CardBg" Color="#131315"/>
    <SolidColorBrush x:Key="CardBorder" Color="#202023"/>
    <SolidColorBrush x:Key="Accent" Color="#F4F4F5"/>
    <SolidColorBrush x:Key="HeroBg" Color="#121214"/>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource CardBg}"/>
      <Setter Property="BorderBrush" Value="{StaticResource CardBorder}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="16"/>
      <Setter Property="Padding" Value="20"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="BorderBrush" Value="#2E2E33"/></Trigger>
      </Style.Triggers>
    </Style>

    <Style x:Key="Label" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>

    <!-- Dicas de ajuda no tema escuro (vale pra todas) -->
    <Style TargetType="ToolTip">
      <Setter Property="Foreground" Value="#ECECEE"/>
      <Setter Property="Background" Value="#1C1C1F"/>
      <Setter Property="BorderBrush" Value="#333339"/>
      <Setter Property="HasDropShadow" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToolTip">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="11,7" MaxWidth="340">
              <TextBlock Text="{TemplateBinding Content}" Foreground="{TemplateBinding Foreground}" FontSize="12" TextWrapping="Wrap"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Botões -->
    <Style x:Key="BaseButton" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="18,10"/>
      <Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Grid.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Grid.RenderTransform>
              <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10"/>
              <Border x:Name="hl" CornerRadius="10" Background="#808088" Opacity="0"/>
              <ContentPresenter Margin="{TemplateBinding Padding}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hl" Storyboard.TargetProperty="Opacity" To="0.14" Duration="0:0:0.140"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hl" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="root" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="0.96" Duration="0:0:0.090"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="root" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="0.96" Duration="0:0:0.090"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="root" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="root" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="root" Property="Opacity" Value="0.35"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#6AA3FF"/>
                <Setter TargetName="bd" Property="BorderThickness" Value="2"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="Foreground" Value="#0B0B0C"/>
    </Style>
    <Style x:Key="Ghost" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="#19191C"/>
      <Setter Property="BorderBrush" Value="#2A2A2E"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Foreground" Value="#D4D4D8"/>
    </Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="#19191C"/>
      <Setter Property="BorderBrush" Value="#3A2A2C"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Foreground" Value="#F87171"/>
    </Style>
    <Style x:Key="Chip" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="#19191C"/>
      <Setter Property="Foreground" Value="#B4B4BB"/>
      <Setter Property="FontWeight" Value="Normal"/>
      <Setter Property="Padding" Value="13,7"/>
      <Setter Property="Margin" Value="0,0,6,6"/>
    </Style>
    <Style x:Key="ChipOn" TargetType="Button" BasedOn="{StaticResource Chip}">
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="Foreground" Value="#0B0B0C"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="WinButton" TargetType="Button">
      <Setter Property="Width" Value="46"/>
      <Setter Property="Height" Value="34"/>
      <Setter Property="Foreground" Value="#A1A1AA"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="Transparent" CornerRadius="8">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="#202023"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Navegação lateral -->
    <Style x:Key="NavGroup" TargetType="TextBlock">
      <Setter Property="Foreground" Value="#55555C"/>
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="14,14,0,6"/>
    </Style>

    <Style x:Key="StepCard" TargetType="Button">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="#ECECEE"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="16" Background="#131315" BorderBrush="#202023" BorderThickness="1" Padding="20,18" Margin="6,0">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#18181B"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3F3F46"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#1F1F23"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#8A8A93"/>
      <Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="GroupName" Value="nav"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid Background="Transparent">
              <Border x:Name="hov" CornerRadius="12" Background="#161618" Opacity="0"/>
              <Border x:Name="sel" CornerRadius="12" Background="#1E1E21" Opacity="0"/>
              <Border x:Name="bar" Width="3" Height="18" CornerRadius="2" Background="{StaticResource Accent}" HorizontalAlignment="Left" Margin="3,0,0,0" RenderTransformOrigin="0.5,0.5">
                <Border.RenderTransform><ScaleTransform ScaleY="0"/></Border.RenderTransform>
              </Border>
              <Grid x:Name="content" Margin="14,9">
                <Grid.RenderTransform><TranslateTransform X="0"/></Grid.RenderTransform>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="30"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <TextBlock x:Name="ic" FontFamily="Segoe MDL2 Assets" FontSize="16" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"
                           Text="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" Foreground="{TemplateBinding Foreground}">
                  <TextBlock.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></TextBlock.RenderTransform>
                </TextBlock>
                <ContentPresenter Grid.Column="1" VerticalAlignment="Center" TextElement.FontSize="13.5"/>
              </Grid>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="#D4D4D8"/>
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.150"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="ic" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1.15" Duration="0:0:0.180"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="ic" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1.15" Duration="0:0:0.180"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.250"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="ic" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1" Duration="0:0:0.250"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="ic" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.250"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter Property="Foreground" Value="#F4F4F5"/>
                <Setter TargetName="ic" Property="Foreground" Value="#F4F4F5"/>
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sel" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.200"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="bar" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.380"><DoubleAnimation.EasingFunction><BackEase EasingMode="EaseOut" Amplitude="0.5"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="content" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="4" Duration="0:0:0.260"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sel" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="bar" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="0" Duration="0:0:0.200"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="content" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Interruptor -->
    <Style x:Key="Toggle" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#D4D4D8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Grid Width="42" Height="24">
                <Border CornerRadius="12" Background="#2A2A2E"/>
                <Border x:Name="trackOn" CornerRadius="12" Background="{StaticResource Accent}" Opacity="0"/>
                <Grid x:Name="slide" HorizontalAlignment="Left" Margin="3,0,0,0" Width="18" Height="18">
                  <Grid.RenderTransform><TranslateTransform X="0"/></Grid.RenderTransform>
                  <Ellipse x:Name="knob" RenderTransformOrigin="0.5,0.5">
                    <Ellipse.Fill><SolidColorBrush Color="#8A8A93"/></Ellipse.Fill>
                    <Ellipse.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Ellipse.RenderTransform>
                  </Ellipse>
                </Grid>
              </Grid>
              <ContentPresenter Margin="10,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="trackOn" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.180"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="slide" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="18" Duration="0:0:0.260"><DoubleAnimation.EasingFunction><BackEase EasingMode="EaseOut" Amplitude="0.4"/></DoubleAnimation.EasingFunction></DoubleAnimation><ColorAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(Shape.Fill).(SolidColorBrush.Color)" To="#0B0B0C" Duration="0:0:0.180"><ColorAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></ColorAnimation.EasingFunction></ColorAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="trackOn" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.180"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="slide" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0" Duration="0:0:0.220"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><ColorAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(Shape.Fill).(SolidColorBrush.Color)" To="#8A8A93" Duration="0:0:0.180"><ColorAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></ColorAnimation.EasingFunction></ColorAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1.12" Duration="0:0:0.140"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1.12" Duration="0:0:0.140"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
                <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1" Duration="0:0:0.200"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.200"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Marcador circular dos cartões -->
    <Style x:Key="CardCheck" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="26" Height="26" Background="Transparent">
              <Ellipse x:Name="ring" Stroke="#3A3A3F" StrokeThickness="2"/>
              <Ellipse x:Name="fill" Fill="{StaticResource Accent}" Visibility="Collapsed"/>
              <TextBlock x:Name="tick" Text="&#xE73E;" FontFamily="Segoe MDL2 Assets" FontSize="12" Foreground="#0B0B0C"
                         HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ring" Property="Stroke" Value="#A1A1AA"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="fill" Property="Visibility" Value="Visible"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
                <Setter TargetName="ring" Property="Visibility" Value="Collapsed"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Barra de progresso fina -->
    <Style x:Key="Slim" TargetType="ProgressBar">
      <Setter Property="Height" Value="6"/>
      <Setter Property="Foreground" Value="{StaticResource Accent}"/>
      <Setter Property="Maximum" Value="100"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid>
              <Border x:Name="PART_Track" Background="#232326" CornerRadius="3"/>
              <Border x:Name="PART_Indicator" Background="{TemplateBinding Foreground}" CornerRadius="3" HorizontalAlignment="Left"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Barra de rolagem discreta -->
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/>
      <Setter Property="MinWidth" Value="8"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate TargetType="Thumb">
                      <Border Background="#323236" CornerRadius="4" Margin="1,0"/>
                    </ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Search" TargetType="TextBox">
      <Setter Property="Foreground" Value="#ECECEE"/>
      <Setter Property="CaretBrush" Value="#E4E4E7"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border Background="#131315" BorderBrush="#2A2A2E" BorderThickness="1" CornerRadius="10" Padding="36,9,12,9">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border Name="RootBorder" Background="#0B0B0C" BorderBrush="#202023" BorderThickness="1">
    <Grid>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="262"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- ===================== BARRA LATERAL ===================== -->
      <Border Grid.Column="0" Background="#0E0E10" BorderBrush="#1C1C1F" BorderThickness="0,0,1,0">
        <Grid Margin="18,20,18,18">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <StackPanel Orientation="Horizontal" Margin="6,0,0,18">
            <Grid Width="42" Height="42" Background="Transparent">
              <Grid.Triggers>
                <EventTrigger RoutedEvent="UIElement.MouseEnter">
                  <BeginStoryboard><Storyboard>
                    <DoubleAnimation Storyboard.TargetName="LogoStar" Storyboard.TargetProperty="(UIElement.RenderTransform).(RotateTransform.Angle)" By="90" Duration="0:0:0.700"><DoubleAnimation.EasingFunction><BackEase EasingMode="EaseOut" Amplitude="0.6"/></DoubleAnimation.EasingFunction></DoubleAnimation>
                  </Storyboard></BeginStoryboard>
                </EventTrigger>
              </Grid.Triggers>
              <Border CornerRadius="12" Background="{StaticResource Accent}">
              </Border>
              <Path Name="LogoStar" Data="M 21,7 L 24.5,17.5 L 35,21 L 24.5,24.5 L 21,35 L 17.5,24.5 L 7,21 L 17.5,17.5 Z" Fill="#0B0B0C" RenderTransformOrigin="0.5,0.5">
                <Path.RenderTransform><RotateTransform Angle="0"/></Path.RenderTransform>
              </Path>
            </Grid>
            <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
              <TextBlock Text="Astra" FontSize="20" FontWeight="Bold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
              <TextBlock Text="Cleaner Optimizations" FontSize="11" Foreground="{StaticResource Muted}"/>
            </StackPanel>
          </StackPanel>

          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Margin="0,-8,0,10">
          <StackPanel>
            <RadioButton Name="NavDashboard" Style="{StaticResource Nav}" Tag="&#xE80F;" Content="Início"/>
            <TextBlock Text="DEIXAR O PC MAIS RÁPIDO" Style="{StaticResource NavGroup}"/>
            <RadioButton Name="NavDiag" Style="{StaticResource Nav}" Tag="&#xE9D9;"><DockPanel LastChildFill="True"><Border Name="BadgeDiag" DockPanel.Dock="Right" Visibility="Collapsed" CornerRadius="9" Background="#1E3A8A" Padding="7,1,7,2" Margin="6,0,6,0" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Border.RenderTransform><TextBlock Name="BadgeDiagText" Text="" FontSize="11" FontWeight="Bold" Foreground="#DBEAFE"/></Border><TextBlock Text="Verificar problemas"/></DockPanel></RadioButton>
            <RadioButton Name="NavGame" Style="{StaticResource Nav}" Tag="&#xE7FC;"><DockPanel LastChildFill="True"><Border Name="BadgeGame" DockPanel.Dock="Right" Visibility="Collapsed" CornerRadius="9" Background="#1E3A8A" Padding="7,1,7,2" Margin="6,0,6,0" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Border.RenderTransform><TextBlock Name="BadgeGameText" Text="" FontSize="11" FontWeight="Bold" Foreground="#DBEAFE"/></Border><TextBlock Text="Jogos: FPS e lag"/></DockPanel></RadioButton>
            <RadioButton Name="NavTweaks" Style="{StaticResource Nav}" Tag="&#xE945;" Content="Ajustes do Windows"/>
            <RadioButton Name="NavClean" Style="{StaticResource Nav}" Tag="&#xE74D;" Content="Limpar espaço"/>
            <RadioButton Name="NavStartup" Style="{StaticResource Nav}" Tag="&#xE7E8;" Content="Programas ao ligar"/>
            <TextBlock Text="PROGRAMAS" Style="{StaticResource NavGroup}"/>
            <RadioButton Name="NavPrograms" Style="{StaticResource Nav}" Tag="&#xE71D;"><DockPanel LastChildFill="True"><Border Name="BadgePrograms" DockPanel.Dock="Right" Visibility="Collapsed" CornerRadius="9" Background="#1E3A8A" Padding="7,1,7,2" Margin="6,0,6,0" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Border.RenderTransform><TextBlock Name="BadgeProgramsText" Text="" FontSize="11" FontWeight="Bold" Foreground="#DBEAFE"/></Border><TextBlock Text="Meus programas"/></DockPanel></RadioButton>
            <RadioButton Name="NavDownloads" Style="{StaticResource Nav}" Tag="&#xE896;"><DockPanel LastChildFill="True"><Border Name="BadgeDownloads" DockPanel.Dock="Right" Visibility="Collapsed" CornerRadius="9" Background="#1E3A8A" Padding="7,1,7,2" Margin="6,0,6,0" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Border.RenderTransform><TextBlock Name="BadgeDownloadsText" Text="" FontSize="11" FontWeight="Bold" Foreground="#DBEAFE"/></Border><TextBlock Text="Baixar programas"/></DockPanel></RadioButton>
            <TextBlock Text="CONSERTAR" Style="{StaticResource NavGroup}"/>
            <RadioButton Name="NavTools" Style="{StaticResource Nav}" Tag="&#xE90F;" Content="Ferramentas"/>
            <RadioButton Name="NavFixs" Style="{StaticResource Nav}" Tag="&#xE713;" Content="FIXS (jogos)"/>
            <RadioButton Name="NavCompat" Style="{StaticResource Nav}" Tag="&#xE72E;" Content="Compatibilidade"/>
            <TextBlock Text="ACOMPANHAR" Style="{StaticResource NavGroup}"/>
            <RadioButton Name="NavMonitor" Style="{StaticResource Nav}" Tag="&#xE9F9;" Content="O que está pesando"/>
            <RadioButton Name="NavHistory" Style="{StaticResource Nav}" Tag="&#xE81C;" Content="Desfazer mudanças"/>
            <TextBlock Text="AVANÇADO" Style="{StaticResource NavGroup}"/>
            <RadioButton Name="NavRisk" Style="{StaticResource Nav}" Tag="&#xE7BA;" Foreground="#F87171" FontWeight="Bold">
              <TextBlock Text="Avançado (cuidado)" FontWeight="SemiBold" Foreground="#F87171"/>
            </RadioButton>
          </StackPanel>
          </ScrollViewer>

          <Border Grid.Row="2" CornerRadius="14" Background="#141416" BorderBrush="#222225" BorderThickness="1" Padding="14">
            <StackPanel>
              <StackPanel Orientation="Horizontal">
                <Grid Width="44" Height="44">
                  <Ellipse Stroke="#2A2A2E" StrokeThickness="5"/>
                  <Path Name="MiniArc" Stroke="{StaticResource Accent}" StrokeThickness="5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
                  <TextBlock Name="MiniScore" Text="--" FontSize="12" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Grid>
                <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="Nota do PC" FontWeight="SemiBold"/>
                  <TextBlock Name="MiniScoreLabel" Text="analisando..." FontSize="11" Foreground="{StaticResource Muted}"/>
                </StackPanel>
              </StackPanel>
              <TextBlock Name="VersionText" Text="" FontSize="11" Foreground="{StaticResource Faint}" Margin="0,12,0,0"/>
            </StackPanel>
          </Border>
        </Grid>
      </Border>

      <!-- ===================== CONTEÚDO ===================== -->
      <Grid Grid.Column="1">
        <Grid.RowDefinitions>
          <RowDefinition Height="76"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Cabeçalho / barra de título -->
        <Grid Grid.Row="0" Margin="32,0,10,0">
          <StackPanel VerticalAlignment="Center" Margin="0,8,0,0">
            <TextBlock Name="PageTitle" Text="Painel" FontSize="24" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
            <TextBlock Name="PageSubtitle" Text="Visão geral do seu computador" Foreground="{StaticResource Muted}"/>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,8,0,0">
            <Border Name="LivePill" CornerRadius="14" Background="#141416" BorderBrush="#232326" BorderThickness="1" Padding="12,6,14,6" Margin="0,0,14,0"
                    VerticalAlignment="Center" WindowChrome.IsHitTestVisibleInChrome="True" Cursor="Hand"
                    ToolTip="Uso do processador e da memória, atualizado a cada segundo. Clique para abrir o Painel.">
              <StackPanel Orientation="Horizontal">
                <Grid Width="8" Height="8" VerticalAlignment="Center">
                  <Ellipse Fill="#4ADE80" RenderTransformOrigin="0.5,0.5" Opacity="0">
                    <Ellipse.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Ellipse.RenderTransform>
                    <Ellipse.Triggers>
                      <EventTrigger RoutedEvent="FrameworkElement.Loaded">
                        <BeginStoryboard><Storyboard RepeatBehavior="Forever">
                          <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" From="0.7" To="2.4" Duration="0:0:1.600"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation>
                          <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" From="0.7" To="2.4" Duration="0:0:1.600"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation>
                          <DoubleAnimation Storyboard.TargetProperty="Opacity" From="0.55" To="0" Duration="0:0:1.600"/>
                        </Storyboard></BeginStoryboard>
                      </EventTrigger>
                    </Ellipse.Triggers>
                  </Ellipse>
                  <Ellipse Name="LiveDot" Fill="#4ADE80"/>
                </Grid>
                <TextBlock Name="LiveLabel" Text="AO VIVO" FontSize="11" FontWeight="Bold" Foreground="#E4E4E7" Margin="8,0,0,0" VerticalAlignment="Center"/>
                <Border Width="1" Height="12" Background="#2E2E32" Margin="10,0" VerticalAlignment="Center"/>
                <TextBlock Name="LiveCpu" Text="CPU --%" FontSize="11" FontWeight="SemiBold" Foreground="#A1A1AA" VerticalAlignment="Center" MinWidth="52"/>
                <TextBlock Text="·" FontSize="11" Foreground="#55555C" Margin="6,0" VerticalAlignment="Center"/>
                <TextBlock Name="LiveRam" Text="RAM --%" FontSize="11" FontWeight="SemiBold" Foreground="#A1A1AA" VerticalAlignment="Center" MinWidth="56"/>
                <TextBlock Name="LiveTempSep" Text="·" FontSize="11" Foreground="#55555C" Margin="6,0" VerticalAlignment="Center" Visibility="Collapsed"/>
                <TextBlock Name="LiveTemp" Text="" FontSize="11" FontWeight="SemiBold" Foreground="#A1A1AA" VerticalAlignment="Center" Visibility="Collapsed"/>
              </StackPanel>
            </Border>
            <Button Name="BtnMin" Style="{StaticResource WinButton}" Content="&#xE921;"/>
            <Button Name="BtnMax" Style="{StaticResource WinButton}" Content="&#xE922;"/>
            <Button Name="BtnClose" Style="{StaticResource WinButton}" Content="&#xE8BB;"/>
          </StackPanel>
        </Grid>

        <!-- ========== PAINEL ========== -->
        <ScrollViewer Name="PageDashboard" Grid.Row="1" VerticalScrollBarVisibility="Auto">
          <StackPanel Margin="32,6,28,24">
            <Border CornerRadius="20" Background="{StaticResource HeroBg}" BorderBrush="#232326" BorderThickness="1" Padding="30,26">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <Grid Width="150" Height="150">
                  <Ellipse Stroke="#232326" StrokeThickness="12"/>
                  <Path Name="ScoreArc" Stroke="{StaticResource Accent}" StrokeThickness="12" StrokeStartLineCap="Round" StrokeEndLineCap="Round">
                  </Path>
                  <StackPanel HorizontalAlignment="Center" VerticalAlignment="Center">
                    <TextBlock Name="ScoreText" Text="--" FontSize="44" FontWeight="Bold" HorizontalAlignment="Center" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                    <TextBlock Text="de 100" Foreground="{StaticResource Muted}" HorizontalAlignment="Center" Margin="0,-4,0,0"/>
                  </StackPanel>
                </Grid>
                <StackPanel Grid.Column="1" Margin="32,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="NOTA DO PC" Style="{StaticResource Label}" Foreground="#E4E4E7"/>
                  <TextBlock Name="ScoreTitle" Text="Analisando seu PC..." FontSize="26" FontWeight="SemiBold" Margin="0,6,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Name="ScoreSub" Text="" Foreground="#A1A1AA" TextWrapping="Wrap" Margin="0,6,0,0" MaxWidth="560" HorizontalAlignment="Left"/>
                  <StackPanel Orientation="Horizontal" Margin="0,20,0,0">
                    <Button Name="BtnQuickOptimize" Style="{StaticResource Primary}">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE945;" FontFamily="Segoe MDL2 Assets" VerticalAlignment="Center" Margin="0,0,8,0"/>
                        <TextBlock Text="Otimizar agora"/>
                      </StackPanel>
                    </Button>
                    <Button Name="BtnQuickClean" Style="{StaticResource Ghost}">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE9D9;" FontFamily="Segoe MDL2 Assets" VerticalAlignment="Center" Margin="0,0,8,0"/>
                        <TextBlock Text="Diagnosticar PC"/>
                      </StackPanel>
                    </Button>
                  </StackPanel>
                </StackPanel>
              </Grid>
            </Border>

            <!-- Por onde começar -->
            <TextBlock Text="POR ONDE COMEÇAR" Style="{StaticResource Label}" Margin="2,22,0,10"/>
            <UniformGrid Columns="3" Margin="-6,0,-6,0">
              <Button Name="BtnStep1" Style="{StaticResource StepCard}">
                <StackPanel>
                  <StackPanel Orientation="Horizontal">
                    <Border Width="28" Height="28" CornerRadius="14" Background="#F4F4F5"><TextBlock Text="1" FontWeight="Bold" Foreground="#0B0B0C" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                    <TextBlock Text="&#xE9D9;" FontFamily="Segoe MDL2 Assets" FontSize="18" Foreground="#A1A1AA" VerticalAlignment="Center" Margin="12,0,0,0"/>
                  </StackPanel>
                  <TextBlock Text="Verificar problemas" FontSize="15" FontWeight="SemiBold" Margin="0,14,0,0"/>
                  <TextBlock Text="O Astra olha o PC inteiro e mostra o que está errado ou atrasando, em ordem de importância." Foreground="#8A8A93" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
                </StackPanel>
              </Button>
              <Button Name="BtnStep2" Style="{StaticResource StepCard}">
                <StackPanel>
                  <StackPanel Orientation="Horizontal">
                    <Border Width="28" Height="28" CornerRadius="14" Background="#F4F4F5"><TextBlock Text="2" FontWeight="Bold" Foreground="#0B0B0C" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                    <TextBlock Text="&#xE7FC;" FontFamily="Segoe MDL2 Assets" FontSize="18" Foreground="#A1A1AA" VerticalAlignment="Center" Margin="12,0,0,0"/>
                  </StackPanel>
                  <TextBlock Text="Deixar pronto para jogar" FontSize="15" FontWeight="SemiBold" Margin="0,14,0,0"/>
                  <TextBlock Text="Mais FPS e menos input lag: um botão aplica tudo o que é recomendado para o seu PC." Foreground="#8A8A93" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
                </StackPanel>
              </Button>
              <Button Name="BtnStep3" Style="{StaticResource StepCard}">
                <StackPanel>
                  <StackPanel Orientation="Horizontal">
                    <Border Width="28" Height="28" CornerRadius="14" Background="#F4F4F5"><TextBlock Text="3" FontWeight="Bold" Foreground="#0B0B0C" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                    <TextBlock Text="&#xE74D;" FontFamily="Segoe MDL2 Assets" FontSize="18" Foreground="#A1A1AA" VerticalAlignment="Center" Margin="12,0,0,0"/>
                  </StackPanel>
                  <TextBlock Text="Limpar espaço" FontSize="15" FontWeight="SemiBold" Margin="0,14,0,0"/>
                  <TextBlock Text="Apaga arquivos temporários e caches que só ocupam lugar. Nada pessoal é apagado." Foreground="#8A8A93" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
                </StackPanel>
              </Button>
            </UniformGrid>
            <TextBlock Text="Tudo o que o Astra muda fica guardado em Desfazer mudanças e pode voltar como era com 1 clique." Foreground="#55555C" FontSize="11.5" Margin="2,10,0,0"/>

            <!-- Uso ao vivo -->
            <UniformGrid Columns="4" Margin="-6,16,-6,0">
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <DockPanel>
                    <Border Width="34" Height="34" CornerRadius="10" Background="#1C1C1F">
                      <TextBlock Text="&#xE950;" FontFamily="Segoe MDL2 Assets" Foreground="#E4E4E7" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="PROCESSADOR" Style="{StaticResource Label}" VerticalAlignment="Center" Margin="10,0,0,0"/>
                  </DockPanel>
                  <TextBlock Name="CpuText" Text="--%" FontSize="32" FontWeight="Bold" Margin="0,14,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Name="CpuSub" Text="uso em tempo real" Foreground="{StaticResource Muted}" FontSize="12" TextTrimming="CharacterEllipsis"/>
                  <Canvas Name="CpuSpark" Height="38" Margin="0,12,0,0" ClipToBounds="True">
                    <Polyline Name="CpuLine" Stroke="#E4E4E7" StrokeThickness="2" StrokeLineJoin="Round"/>
                  </Canvas>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <DockPanel>
                    <Border Width="34" Height="34" CornerRadius="10" Background="#1C1C1F">
                      <TextBlock Text="&#xE964;" FontFamily="Segoe MDL2 Assets" Foreground="#A1A1AA" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="MEMÓRIA RAM" Style="{StaticResource Label}" VerticalAlignment="Center" Margin="10,0,0,0"/>
                  </DockPanel>
                  <TextBlock Name="RamText" Text="--%" FontSize="32" FontWeight="Bold" Margin="0,14,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Name="RamSub" Text="" Foreground="{StaticResource Muted}" FontSize="12"/>
                  <Canvas Name="RamSpark" Height="38" Margin="0,12,0,0" ClipToBounds="True">
                    <Polyline Name="RamLine" Stroke="#A1A1AA" StrokeThickness="2" StrokeLineJoin="Round"/>
                  </Canvas>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <DockPanel>
                    <Border Width="34" Height="34" CornerRadius="10" Background="#1C1C1F">
                      <TextBlock Text="&#xEDA2;" FontFamily="Segoe MDL2 Assets" Foreground="#A1A1AA" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Name="DiskLabel" Text="DISCO" Style="{StaticResource Label}" VerticalAlignment="Center" Margin="10,0,0,0"/>
                  </DockPanel>
                  <TextBlock Name="DiskText" Text="--%" FontSize="32" FontWeight="Bold" Margin="0,14,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Name="DiskSub" Text="" Foreground="{StaticResource Muted}" FontSize="12"/>
                  <ProgressBar Name="DiskBar" Style="{StaticResource Slim}" Margin="0,28,0,0" Foreground="#A1A1AA"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <DockPanel>
                    <Border Width="34" Height="34" CornerRadius="10" Background="#1C1C1F">
                      <TextBlock Text="&#xE9CA;" FontFamily="Segoe MDL2 Assets" Foreground="#A1A1AA" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="TEMPERATURA" Style="{StaticResource Label}" VerticalAlignment="Center" Margin="10,0,0,0"/>
                  </DockPanel>
                  <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                    <StackPanel>
                      <TextBlock Name="TempGpuText" Text="--" FontSize="32" FontWeight="Bold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                      <TextBlock Text="placa de vídeo" Foreground="{StaticResource Muted}" FontSize="12"/>
                    </StackPanel>
                    <StackPanel Margin="22,0,0,0">
                      <TextBlock Name="TempCpuText" Text="--" FontSize="32" FontWeight="Bold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                      <TextBlock Text="processador" Foreground="{StaticResource Muted}" FontSize="12"/>
                    </StackPanel>
                  </StackPanel>
                  <TextBlock Name="TempSub" Text="lendo sensores..." Foreground="{StaticResource Faint}" FontSize="11" TextWrapping="Wrap" Margin="0,10,0,0"/>
                </StackPanel>
              </Border>
            </UniformGrid>

            <UniformGrid Columns="3" Margin="-6,6,-6,0">
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <TextBlock Text="MODO DESEMPENHO MÁXIMO" Style="{StaticResource Label}"/>
                  <DockPanel Margin="0,12,0,0">
                    <CheckBox Name="TogglePower" Style="{StaticResource Toggle}" DockPanel.Dock="Right"/>
                    <TextBlock Name="PlanText" Text="Plano: --" FontSize="15" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"/>
                  </DockPanel>
                  <TextBlock Text="Ativa o plano de energia Astra. Desligar volta ao plano que você usava." Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,8,0,0"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <TextBlock Text="OTIMIZAÇÕES ATIVAS" Style="{StaticResource Label}"/>
                  <TextBlock Name="AppliedText" Text="--" FontSize="26" FontWeight="Bold" Margin="0,8,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <ProgressBar Name="AppliedBar" Style="{StaticResource Slim}" Margin="0,10,0,0"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}" Margin="6">
                <StackPanel>
                  <TextBlock Text="ESPAÇO LIBERADO PELO ASTRA" Style="{StaticResource Label}"/>
                  <TextBlock Name="FreedText" Text="0 B" FontSize="26" FontWeight="Bold" Margin="0,8,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Name="FreedSub" Text="Nenhuma limpeza feita ainda" Foreground="{StaticResource Muted}" FontSize="12" Margin="0,4,0,0"/>
                </StackPanel>
              </Border>
            </UniformGrid>

            <Border Style="{StaticResource Card}" Margin="0,12,0,0">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <Grid.RowDefinitions>
                  <RowDefinition Height="Auto"/>
                  <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <StackPanel Grid.Row="0" Grid.Column="0" Margin="0,0,16,14">
                  <TextBlock Text="SISTEMA" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoOs" Text="--" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
                <StackPanel Grid.Row="0" Grid.Column="1" Margin="0,0,16,14">
                  <TextBlock Text="PROCESSADOR" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoCpu" Text="--" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
                <StackPanel Grid.Row="0" Grid.Column="2" Margin="0,0,0,14">
                  <TextBlock Text="PLACA DE VÍDEO" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoGpu" Text="--" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
                <StackPanel Grid.Row="1" Grid.Column="0" Margin="0,0,16,0">
                  <TextBlock Text="MEMÓRIA" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoRam" Text="--" Margin="0,4,0,0"/>
                </StackPanel>
                <StackPanel Grid.Row="1" Grid.Column="1" Margin="0,0,16,0">
                  <TextBlock Text="TEMPO LIGADO" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoUptime" Text="--" Margin="0,4,0,0"/>
                </StackPanel>
                <StackPanel Grid.Row="1" Grid.Column="2">
                  <TextBlock Text="PROCESSOS EM EXECUÇÃO" Style="{StaticResource Label}"/>
                  <TextBlock Name="InfoProcs" Text="--" Margin="0,4,0,0"/>
                </StackPanel>
              </Grid>
            </Border>
          </StackPanel>
        </ScrollViewer>


        <!-- ========== DIAGNÓSTICO ========== -->
        <Grid Name="PageDiag" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Background="{StaticResource HeroBg}" Padding="24,20" Margin="0,0,0,12">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Grid Width="96" Height="96">
                <Ellipse Stroke="#232326" StrokeThickness="8"/>
                <Path Name="DiagArc" Stroke="{StaticResource Accent}" StrokeThickness="8" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
                <StackPanel HorizontalAlignment="Center" VerticalAlignment="Center">
                  <TextBlock Name="DiagScore" Text="--" FontSize="28" FontWeight="Bold" HorizontalAlignment="Center" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                  <TextBlock Text="nota do PC" FontSize="10.5" Foreground="{StaticResource Muted}" HorizontalAlignment="Center" Margin="0,-3,0,0"/>
                </StackPanel>
              </Grid>
              <StackPanel Grid.Column="1" Margin="24,0,16,0" VerticalAlignment="Center">
                <TextBlock Name="DiagTitle" Text="Analise o seu PC" FontSize="22" FontWeight="SemiBold" TextWrapping="Wrap" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                <TextBlock Name="DiagSub" Text="O Astra verifica o seu PC e mostra só o que vale a pena mudar." Foreground="#A1A1AA" TextWrapping="Wrap" Margin="0,6,0,0"/>
              </StackPanel>
              <StackPanel Grid.Column="2" VerticalAlignment="Center">
                <Button Name="BtnDiagApply" Style="{StaticResource Primary}" Content="Corrigir tudo" Margin="0" MinWidth="170"/>
                <Button Name="BtnDiagRun" Style="{StaticResource Ghost}" Content="Analisar de novo" Margin="0,8,0,0" MinWidth="170"/>
                <TextBlock Name="DiagSelCount" Text="" Foreground="{StaticResource Faint}" FontSize="11" HorizontalAlignment="Center" Margin="0,6,0,0"/>
              </StackPanel>
            </Grid>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="0,0,8,14">
              <WrapPanel Name="DiagFacts" Margin="0,0,0,6"/>
              <StackPanel Name="DiagPanel"/>
            </StackPanel>
          </ScrollViewer>
        </Grid>

        <!-- ========== OTIMIZAÇÕES ========== -->
        <Grid Name="PageTweaks" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Grid Margin="0,0,0,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Grid MaxWidth="420" HorizontalAlignment="Left" Width="360">
              <TextBox Name="SearchBox" Style="{StaticResource Search}"/>
              <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" Foreground="{StaticResource Muted}" Margin="13,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
              <TextBlock Name="SearchHint" Text="Buscar otimização..." Foreground="{StaticResource Faint}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            </Grid>
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
              <TextBlock Text="Ligar perfil:" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <Button Name="BtnPresetRec" Style="{StaticResource Chip}" Content="Recomendado"/>
              <Button Name="BtnPresetGamer" Style="{StaticResource Chip}" Content="Gamer" Margin="0"/>
            </StackPanel>
          </Grid>
          <Grid Grid.Row="1" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <WrapPanel Name="CategoryChips"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
              <TextBlock Text="Ordenar:" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <Button Name="BtnSortDefault" Style="{StaticResource ChipOn}" Content="Padrão"/>
              <Button Name="BtnSortPerf" Style="{StaticResource Chip}" Content="Mais desempenho"/>
              <Button Name="BtnDensity" Style="{StaticResource Chip}" Content="Compacto" Margin="10,0,0,0" ToolTip="Deixa os cards mais baixos para caber mais na tela"/>
            </StackPanel>
          </Grid>
          <Border Grid.Row="2" CornerRadius="10" Background="#141416" BorderBrush="#202023" BorderThickness="1" Padding="14,8" Margin="0,0,0,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="&#xE9D2;" FontFamily="Segoe MDL2 Assets" Foreground="{StaticResource Muted}" FontSize="13" VerticalAlignment="Center" Margin="0,0,10,0"/>
              <TextBlock Name="TweakSummary" Text="" Foreground="#B4B4BB" FontSize="12" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <ScrollViewer Grid.Row="3" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="TweaksPanel" Margin="0,0,8,8"/>
          </ScrollViewer>
          <Border Grid.Row="4" CornerRadius="16" Background="#131315" BorderBrush="#252528" BorderThickness="1" Padding="18,12" Margin="0,8,0,14">
            <DockPanel LastChildFill="False">
              <StackPanel DockPanel.Dock="Left" VerticalAlignment="Center">
                <TextBlock Name="SelCount" Text="Nenhuma alteração" FontWeight="SemiBold" FontSize="14"/>
                <TextBlock Name="SelHint" Text="Ligue ou desligue os interruptores e clique em Aplicar" Foreground="{StaticResource Muted}" FontSize="11"/>
              </StackPanel>
              <Button Name="BtnApply" Style="{StaticResource Primary}" Content="Aplicar alterações" DockPanel.Dock="Right" Margin="0"/>
              <Button Name="BtnDiscard" Style="{StaticResource Ghost}" Content="Descartar" DockPanel.Dock="Right"/>
            </DockPanel>
          </Border>
        </Grid>

        <!-- ========== CUIDADO ========== -->
        <Grid Name="PageRisk" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border CornerRadius="16" Background="#1A0F12" BorderBrush="#4A1D22" BorderThickness="1" Padding="20,16" Margin="0,0,0,12">
            <DockPanel>
              <Border Width="38" Height="38" CornerRadius="19" Background="#DC2626" VerticalAlignment="Top" Margin="0,0,16,0">
                <TextBlock Text="!" FontSize="22" FontWeight="Black" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
              <StackPanel>
                <TextBlock Text="Opções avançadas que reduzem a segurança" FontSize="15" FontWeight="SemiBold" Foreground="#FCA5A5"/>
                <TextBlock TextWrapping="Wrap" Foreground="#C4B5B8" FontSize="12" Margin="0,4,0,0"
                           Text="Tudo aqui começa desligado e é opcional. Cada item mostra o risco real. O Astra salva o estado atual antes de mudar, então você pode voltar pelo interruptor ou em Desfazer mudanças. A verificação de problemas não vai tratar como problema o que você escolher aqui."/>
              </StackPanel>
            </DockPanel>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="RiskPanel" Margin="0,0,8,8"/>
          </ScrollViewer>
          <Border Grid.Row="2" CornerRadius="16" Background="#131315" BorderBrush="#3A2A2C" BorderThickness="1" Padding="18,12" Margin="0,8,0,14">
            <DockPanel LastChildFill="False">
              <StackPanel DockPanel.Dock="Left" VerticalAlignment="Center">
                <TextBlock Name="RiskSelCount" Text="Nenhuma alteração" FontWeight="SemiBold" FontSize="14"/>
                <TextBlock Text="Ligue só o que você entende. Desligar volta ao estado anterior." Foreground="{StaticResource Muted}" FontSize="11"/>
              </StackPanel>
              <Button Name="BtnRiskApply" Style="{StaticResource Danger}" Content="Aplicar alterações" DockPanel.Dock="Right" Margin="0"/>
              <Button Name="BtnRiskDiscard" Style="{StaticResource Ghost}" Content="Descartar" DockPanel.Dock="Right" Visibility="Collapsed"/>
            </DockPanel>
          </Border>
        </Grid>

        <!-- ========== LIMPEZA ========== -->
        <Grid Name="PageClean" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border CornerRadius="20" Background="{StaticResource HeroBg}" BorderBrush="#232326" BorderThickness="1" Padding="26,22" Margin="0,0,0,14">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Border Width="64" Height="64" CornerRadius="18" Background="{StaticResource Accent}">
                <TextBlock Text="&#xE74D;" FontFamily="Segoe MDL2 Assets" FontSize="26" Foreground="#0B0B0C" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
              <StackPanel Grid.Column="1" Margin="20,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="ESPAÇO RECUPERÁVEL" Style="{StaticResource Label}" Foreground="#E4E4E7"/>
                <TextBlock Name="CleanTotal" Text="Clique em Analisar" FontSize="30" FontWeight="Bold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
                <TextBlock Name="CleanSub" Text="Arquivos em uso são ignorados com segurança. A limpeza não pode ser desfeita." Foreground="#A1A1AA" FontSize="12" TextWrapping="Wrap"/>
              </StackPanel>
              <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnScan" Style="{StaticResource Ghost}" Content="Analisar"/>
                <Button Name="BtnClean" Style="{StaticResource Primary}" Content="Limpar selecionados" Margin="0"/>
              </StackPanel>
            </Grid>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <Grid Name="CleanGrid" Margin="0,0,8,14"/>
          </ScrollViewer>
        </Grid>

        <!-- ========== PROGRAMAS ========== -->
        <Grid Name="PagePrograms" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <WrapPanel Name="ProgTabs" Margin="0,0,0,12"/>
          <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,14">
            <DockPanel>
              <StackPanel Name="ProgTopActions" Orientation="Horizontal" DockPanel.Dock="Right" VerticalAlignment="Center"/>
              <Grid Name="ProgSearchBox" Width="300" DockPanel.Dock="Right" Margin="0,0,10,0" VerticalAlignment="Center" Visibility="Collapsed">
                <TextBox Name="ProgSearch" Style="{StaticResource Search}"/>
                <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" Foreground="{StaticResource Muted}" Margin="13,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
                <TextBlock Name="ProgSearchHint" Text="Buscar..." Foreground="{StaticResource Faint}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
              </Grid>
              <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                <TextBlock Name="ProgTitle" Text="" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Name="ProgSub" Text="" Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
              </StackPanel>
            </DockPanel>
          </Border>
          <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="ProgPanel" Margin="0,0,8,8"/>
          </ScrollViewer>
          <Border Name="ProgBar" Grid.Row="3" CornerRadius="16" Background="#131315" BorderBrush="#252528" BorderThickness="1" Padding="18,12" Margin="0,8,0,14">
            <DockPanel LastChildFill="False">
              <TextBlock Name="ProgSelCount" Text="" FontWeight="SemiBold" FontSize="14" VerticalAlignment="Center" DockPanel.Dock="Left"/>
              <Button Name="BtnProgAction" Style="{StaticResource Primary}" Content="" DockPanel.Dock="Right" Margin="0"/>
            </DockPanel>
          </Border>
        </Grid>

        <!-- ========== DOWNLOADS ========== -->
        <Grid Name="PageDownloads" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,14">
            <DockPanel>
              <StackPanel Orientation="Horizontal" DockPanel.Dock="Right" VerticalAlignment="Center">
                <Button Name="BtnKitCreate" Style="{StaticResource Ghost}" Content="Criar kit pós-formatação" Margin="8,0,0,0"/>
                <Button Name="BtnKitUse" Style="{StaticResource Ghost}" Content="Usar kit" Margin="8,0,0,0"/>
                <Button Name="BtnDlRefresh" Style="{StaticResource Ghost}" Content="Verificar de novo" Margin="8,0,0,0"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                <TextBlock Text="Central de downloads" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Text="Drivers, componentes (Visual C++, DirectX, .NET), jogos e programas, baixados e instalados direto, sem abrir sites." Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
                <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
                  <TextBlock Text="&#xE72E;" FontFamily="Segoe MDL2 Assets" Foreground="#4ADE80" FontSize="12" VerticalAlignment="Center"/>
                  <TextBlock Text="Segurança: tudo vem da fonte oficial. Downloads diretos têm a assinatura digital do fabricante conferida antes de abrir. Pelo winget, o instalador é conferido pelo código SHA-256 publicado pela Microsoft. Se algo não bater, o Astra não executa e apaga o arquivo." Foreground="#86EFAC" FontSize="11.5" TextWrapping="Wrap" Margin="8,0,0,0" MaxWidth="900"/>
                </StackPanel>
              </StackPanel>
            </DockPanel>
          </Border>
          <Border Name="DlQueueCard" Grid.Row="1" Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,12" Visibility="Collapsed">
            <StackPanel>
              <DockPanel Margin="0,0,0,6">
                <Button Name="BtnDlClear" Style="{StaticResource Ghost}" Content="Limpar concluídos" DockPanel.Dock="Right" Padding="12,5" Margin="0"/>
                <TextBlock Name="DlQueueTitle" Text="Fila de downloads" FontSize="14" FontWeight="SemiBold" VerticalAlignment="Center"/>
              </DockPanel>
              <StackPanel Name="DlQueuePanel"/>
            </StackPanel>
          </Border>
          <DockPanel Grid.Row="2" Margin="0,0,0,10">
            <Grid Width="260" DockPanel.Dock="Right" VerticalAlignment="Center">
              <TextBox Name="DlSearch" Style="{StaticResource Search}"/>
              <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" Foreground="{StaticResource Muted}" Margin="13,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
              <TextBlock Name="DlSearchHint" Text="Filtrar..." Foreground="{StaticResource Faint}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            </Grid>
            <StackPanel>
              <WrapPanel Name="DlCats" Margin="0,0,0,8"/>
              <WrapPanel Name="DlStatusChips"/>
            </StackPanel>
          </DockPanel>
          <ScrollViewer Grid.Row="3" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="DlPanel" Margin="0,0,8,8"/>
          </ScrollViewer>
          <Border Grid.Row="4" CornerRadius="16" Background="#131315" BorderBrush="#252528" BorderThickness="1" Padding="18,12" Margin="0,8,0,14">
            <DockPanel LastChildFill="False">
              <TextBlock Name="DlSelCount" Text="" FontWeight="SemiBold" FontSize="14" VerticalAlignment="Center" DockPanel.Dock="Left"/>
              <Button Name="BtnDlGo" Style="{StaticResource Primary}" Content="Baixar e instalar" DockPanel.Dock="Right" Margin="0"/>
              <Button Name="BtnDlRec" Style="{StaticResource Ghost}" Content="Marcar recomendados que faltam" DockPanel.Dock="Right" Margin="0,0,10,0"/>
            </DockPanel>
          </Border>
        </Grid>

        <!-- ========== INICIALIZAÇÃO ========== -->
        <Grid Name="PageStartup" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Margin="0,0,0,12">
            <DockPanel>
              <Button Name="BtnStartupRefresh" Style="{StaticResource Ghost}" Content="Atualizar lista" DockPanel.Dock="Right" Margin="0" VerticalAlignment="Center"/>
              <StackPanel Margin="0,0,16,0" VerticalAlignment="Center">
                <TextBlock Name="StartupTitle" Text="Programas que abrem com o Windows" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Text="Tudo o que roda sozinho no seu PC, como no Autoruns: programas, tarefas agendadas, serviços, drivers e pontos escondidos. Desligar não apaga nada e pode ser revertido no mesmo interruptor." Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
              </StackPanel>
            </DockPanel>
          </Border>
          <DockPanel Grid.Row="1" Margin="0,0,0,10">
            <CheckBox Name="ChkHideMs" Style="{StaticResource Toggle}" IsChecked="True" Content="Ocultar itens da Microsoft" DockPanel.Dock="Right" VerticalAlignment="Center"/>
            <WrapPanel Name="StartupChips" VerticalAlignment="Center"/>
          </DockPanel>
          <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="StartupPanel" Margin="0,0,8,14"/>
          </ScrollViewer>
        </Grid>

        <!-- ========== FPS E LATÊNCIA ========== -->
        <Grid Name="PageGame" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,14">
            <DockPanel>
              <Button Name="BtnGameCheck" Style="{StaticResource Ghost}" Content="Verificar de novo" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="8,0,0,0"/>
              <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                <TextBlock Text="Checagem para jogos" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Text="O que realmente muda FPS e input lag: memória com XMP/EXPO e em dual channel, monitor na taxa certa, placa de vídeo no slot certo, configurações de latência da NVIDIA e modo MSI. Tweaks comuns do Windows dão pouco perto disso." Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
                <TextBlock Name="GameSummary" Text="" FontSize="13" FontWeight="SemiBold" Foreground="#FDE68A" Margin="0,8,0,0"/>
              </StackPanel>
            </DockPanel>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="GamePanel" Margin="0,0,8,14"/>
          </ScrollViewer>
        </Grid>

        <!-- ========== EM USO AGORA ========== -->
        <Grid Name="PageMonitor" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,14">
            <DockPanel>
              <StackPanel Orientation="Horizontal" DockPanel.Dock="Right" VerticalAlignment="Center">
                <Button Name="BtnPurgeRam" Style="{StaticResource Ghost}" Content="Liberar RAM em espera" Margin="8,0,0,0"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                <TextBlock Text="O que está pesando agora" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Name="ProcSummary" Text="Lendo os processos..." Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"/>
              </StackPanel>
            </DockPanel>
          </Border>
          <DockPanel Grid.Row="1" Margin="0,0,0,10">
            <CheckBox Name="ChkProcHideSys" Style="{StaticResource Toggle}" IsChecked="True" Content="Ocultar processos do Windows" DockPanel.Dock="Right" VerticalAlignment="Center"/>
            <WrapPanel Name="ProcSortChips" VerticalAlignment="Center"/>
          </DockPanel>
          <Grid Grid.Row="2" Margin="16,0,24,6">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="90"/>
              <ColumnDefinition Width="100"/>
              <ColumnDefinition Width="110"/>
              <ColumnDefinition Width="96"/>
            </Grid.ColumnDefinitions>
            <TextBlock Text="PROGRAMA" Style="{StaticResource Label}" Foreground="{StaticResource Faint}"/>
            <TextBlock Grid.Column="1" Text="CPU" Style="{StaticResource Label}" Foreground="{StaticResource Faint}" HorizontalAlignment="Right"/>
            <TextBlock Grid.Column="2" Text="RAM" Style="{StaticResource Label}" Foreground="{StaticResource Faint}" HorizontalAlignment="Right"/>
            <TextBlock Grid.Column="3" Text="DISCO/REDE" Style="{StaticResource Label}" Foreground="{StaticResource Faint}" HorizontalAlignment="Right"/>
          </Grid>
          <ScrollViewer Grid.Row="3" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="ProcPanel" Margin="0,0,8,14"/>
          </ScrollViewer>
        </Grid>

        <!-- ========== FERRAMENTAS ========== -->
        <ScrollViewer Name="PageTools" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel Name="ToolsPanel" Margin="32,6,28,14"/>
        </ScrollViewer>

        <!-- ========== FIXS ========== -->
        <ScrollViewer Name="PageFixs" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel Name="FixsPanel" Margin="32,6,28,14"/>
        </ScrollViewer>

        <!-- ========== COMPATIBILIDADE ========== -->
        <ScrollViewer Name="PageCompat" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel Name="CompatPanel" Margin="32,6,28,14"/>
        </ScrollViewer>

        <!-- ========== HISTÓRICO ========== -->
        <Grid Name="PageHistory" Grid.Row="1" Visibility="Collapsed" Margin="32,6,28,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border Style="{StaticResource Card}" Margin="0,0,0,14">
            <DockPanel LastChildFill="True">
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnExportCfg" Style="{StaticResource Ghost}" Content="Exportar config"/>
                <Button Name="BtnImportCfg" Style="{StaticResource Ghost}" Content="Importar config"/>
                <Button Name="BtnOpenData" Style="{StaticResource Ghost}" Content="Pasta de logs"/>
                <Button Name="BtnRestoreUI" Style="{StaticResource Ghost}" Content="Restauração do Sistema"/>
                <Button Name="BtnUndoAll" Style="{StaticResource Danger}" Content="Desfazer tudo" Margin="0"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                <TextBlock Text="Desfazer de verdade" FontSize="16" FontWeight="SemiBold"/>
                <TextBlock Text="Cada otimização guarda o valor que existia no SEU PC. Desfazer volta exatamente para ele, não para um padrão genérico." Foreground="{StaticResource Muted}" TextWrapping="Wrap" FontSize="12" Margin="0,4,0,0"/>
              </StackPanel>
            </DockPanel>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel Name="HistoryPanel" Margin="0,0,8,14"/>
          </ScrollViewer>
        </Grid>

        <!-- Barra de status -->
        <Border Grid.Row="2" Background="#0E0E10" BorderBrush="#1C1C1F" BorderThickness="0,1,0,0" Padding="32,8,20,8">
          <DockPanel>
            <Button Name="BtnLog" Style="{StaticResource Chip}" DockPanel.Dock="Right" Margin="0" Padding="12,5">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="&#xE9D9;" FontFamily="Segoe MDL2 Assets" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <TextBlock Text="Atividade"/>
              </StackPanel>
            </Button>
            <Ellipse Name="StatusDot" Width="8" Height="8" Fill="#4ADE80" VerticalAlignment="Center" Margin="0,0,10,0"/>
            <ProgressBar Name="BusyBar" Width="90" Height="4" Margin="0,0,10,0" Background="#232326" Foreground="#A1A1AA" BorderThickness="0" Visibility="Collapsed"/>
            <TextBlock Name="LastLog" Text="Pronto" Foreground="{StaticResource Muted}" FontSize="12" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
          </DockPanel>
        </Border>

        <!-- Gaveta de log -->
        <Border Name="LogDrawer" Grid.Row="1" Visibility="Collapsed" VerticalAlignment="Bottom" Margin="32,0,28,10"
                CornerRadius="14" Background="#0E0E10" BorderBrush="#252528" BorderThickness="1" Padding="14" Height="240">
          <Border.Effect><DropShadowEffect Color="Black" BlurRadius="30" ShadowDepth="0" Opacity="0.7"/></Border.Effect>
          <DockPanel>
            <DockPanel DockPanel.Dock="Top" Margin="0,0,0,8">
              <Button Name="BtnLogClose" Style="{StaticResource WinButton}" Content="&#xE8BB;" DockPanel.Dock="Right" Height="26" Width="34"/>
              <TextBlock Text="Atividade" FontWeight="SemiBold" VerticalAlignment="Center"/>
            </DockPanel>
            <TextBox Name="LogBox" IsReadOnly="True" Background="Transparent" Foreground="#A1A1AA" BorderThickness="0"
                     FontFamily="Cascadia Mono, Consolas" FontSize="12" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
          </DockPanel>
        </Border>
      </Grid>

      <!-- ===================== TELA DE CARREGAMENTO ===================== -->
      <Grid Name="SplashOverlay" Grid.ColumnSpan="2" Background="#0B0B0C">
        <Button Name="BtnSplashClose" Style="{StaticResource WinButton}" Content="&#xE8BB;" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,8,10,0"/>
        <StackPanel Width="440" HorizontalAlignment="Center" VerticalAlignment="Center">
          <Grid Width="84" Height="84" HorizontalAlignment="Center">
            <Ellipse Stroke="#1C1C1F" StrokeThickness="3"/>
            <Path Name="SplashSpinner" Stroke="#F4F4F5" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                  Data="M 42,1.5 A 40.5,40.5 0 0 1 82.5,42" RenderTransformOrigin="0.5,0.5">
              <Path.RenderTransform><RotateTransform x:Name="SplashRotate" Angle="0"/></Path.RenderTransform>
            </Path>
            <Border Width="48" Height="48" CornerRadius="14" Background="#F4F4F5" HorizontalAlignment="Center" VerticalAlignment="Center">
              <Path Data="M 24,8 L 28,20 L 40,24 L 28,28 L 24,40 L 20,28 L 8,24 L 20,20 Z" Fill="#0B0B0C"/>
            </Border>
          </Grid>
          <TextBlock Text="Astra" FontSize="30" FontWeight="Bold" HorizontalAlignment="Center" Margin="0,22,0,0" FontFamily="Segoe UI Variable Display, Segoe UI"/>
          <TextBlock Text="Estamos analisando o seu computador" FontSize="15" Foreground="#A1A1AA" HorizontalAlignment="Center" Margin="0,4,0,0"/>
          <TextBlock Text="Verificando hardware, configurações e saúde do sistema para que tudo esteja pronto quando o app abrir." FontSize="12" Foreground="#71717A" TextWrapping="Wrap" TextAlignment="Center" Margin="0,8,0,0"/>
          <ProgressBar Name="SplashBar" Style="{StaticResource Slim}" Height="4" Margin="0,28,0,0" Value="3"/>
          <DockPanel Margin="0,8,0,0">
            <TextBlock Name="SplashPct" Text="0%" FontSize="12" Foreground="#71717A" DockPanel.Dock="Right"/>
            <TextBlock Name="SplashStep" Text="Iniciando..." FontSize="12" Foreground="#A1A1AA" TextTrimming="CharacterEllipsis"/>
          </DockPanel>
          <Border CornerRadius="14" Background="#131315" BorderBrush="#202023" BorderThickness="1" Padding="18,14" Margin="0,22,0,0">
            <StackPanel Name="SplashSteps"/>
          </Border>
          <TextBlock Text="Tudo é lido localmente. Nada sai do seu computador." FontSize="11" Foreground="#55555C" HorizontalAlignment="Center" Margin="0,16,0,0"/>
        </StackPanel>
      </Grid>

      <!-- ===================== DIÁLOGO ===================== -->
      <Grid Name="PickOverlay" Grid.ColumnSpan="2" Background="#CC050506" Visibility="Collapsed">
        <Border Name="PickCard" Width="640" MaxHeight="640" CornerRadius="20" Background="#141416" BorderBrush="#2A2A2E" BorderThickness="1" Padding="26,22"
                HorizontalAlignment="Center" VerticalAlignment="Center">
          <Grid>
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="*"/>
              <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <StackPanel>
              <TextBlock Name="PickTitle" Text="" FontSize="18" FontWeight="SemiBold"/>
              <TextBlock Name="PickSub" Text="" Foreground="#A1A1AA" TextWrapping="Wrap" Margin="0,6,0,12" FontSize="12"/>
            </StackPanel>
            <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
              <StackPanel Name="PickPanel" Margin="0,0,6,0"/>
            </ScrollViewer>
            <DockPanel Grid.Row="2" Margin="0,16,0,0" LastChildFill="False">
              <Button Name="PickAll" Style="{StaticResource Chip}" Content="Marcar todos" DockPanel.Dock="Left"/>
              <Button Name="PickOk" Style="{StaticResource Primary}" Content="OK" DockPanel.Dock="Right" Margin="0"/>
              <Button Name="PickCancel" Style="{StaticResource Ghost}" Content="Cancelar" DockPanel.Dock="Right"/>
            </DockPanel>
          </Grid>
        </Border>
      </Grid>

      <Grid Name="DialogOverlay" Grid.ColumnSpan="2" Background="#CC050506" Visibility="Collapsed">
        <Border Name="DialogCard" Width="460" CornerRadius="20" Background="#141416" BorderBrush="#2A2A2E" BorderThickness="1" Padding="28,24"
                HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5">
          <Border.RenderTransform><ScaleTransform ScaleX="1" ScaleY="1"/></Border.RenderTransform>
          <StackPanel>
            <Border Width="46" Height="46" CornerRadius="14" Background="{StaticResource Accent}" HorizontalAlignment="Left">
              <TextBlock Name="DialogIcon" Text="&#xE945;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#0B0B0C" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <TextBlock Name="DialogTitle" Text="" FontSize="19" FontWeight="SemiBold" Margin="0,16,0,0" TextWrapping="Wrap"/>
            <TextBlock Name="DialogText" Text="" Foreground="#A1A1AA" TextWrapping="Wrap" Margin="0,8,0,0" LineHeight="20"/>
            <Border Name="DialogRestoreBox" Visibility="Collapsed" CornerRadius="12" Background="#101624" BorderBrush="#1E2B4A" BorderThickness="1" Padding="14,12" Margin="0,16,0,0">
              <StackPanel>
                <CheckBox Name="DialogRestore" Style="{StaticResource Toggle}" Content="Criar ponto de restauração do Windows antes"/>
                <TextBlock Text="Opcional. Leva cerca de 1 minuto e serve como segurança extra. Mesmo sem ele, o Astra salva o estado de cada item e você pode desfazer em Desfazer mudanças." Foreground="#8A93A8" FontSize="11" TextWrapping="Wrap" Margin="52,6,0,0"/>
              </StackPanel>
            </Border>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,24,0,0">
              <Button Name="DialogCancel" Style="{StaticResource Ghost}" Content="Cancelar"/>
              <Button Name="DialogOk" Style="{StaticResource Primary}" Content="Confirmar" Margin="0"/>
            </StackPanel>
          </StackPanel>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
'@
# ===== src\core\Logging.ps1 =====
# Astra Cleaner Optimizations - log e pastas de dados

function Get-AstraDataPath {
    $base = Join-Path $env:ProgramData 'AstraCleaner'
    foreach ($p in @($base, (Join-Path $base 'logs'))) {
        if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
    }
    return $base
}

# Pasta de trabalho protegida (só Administradores e SYSTEM escrevem). Usada para downloads
# que vão ser executados como administrador, para ninguém trocar o arquivo no meio do caminho.
function Get-AstraSecureDir {
    param([Parameter(Mandatory)][string]$Name)
    $dir = Join-Path (Join-Path (Get-AstraDataPath) 'tmp') $Name
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    return $dir
}

# Tranca a pasta de dados do Astra em ProgramData. Por padrão qualquer usuário consegue criar
# arquivos ali; como o Astra lê esses arquivos como administrador (ex.: state.json no Desfazer),
# um usuário comum poderia plantar valores de registro. Aqui:
#  - pastas/atalhos falsos (junction) são removidos;
#  - arquivos que não foram criados por Administradores/SYSTEM vão para a quarentena;
#  - dono vira Administradores, herança é cortada e Usuários ficam só com leitura.
function Protect-AstraDataPath {
    $base = Join-Path $env:ProgramData 'AstraCleaner'
    try {
        if (Test-Path -LiteralPath $base) {
            $it = Get-Item -LiteralPath $base -Force
            if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                [IO.Directory]::Delete($base)   # apaga só o atalho, não o destino
            }
        }
        if (-not (Test-Path -LiteralPath $base)) { New-Item -ItemType Directory -Path $base -Force | Out-Null }
        # Administradores, SYSTEM, TrustedInstaller e a sua própria conta (que roda o Astra como admin)
        $trusted = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
        $quar = Join-Path $base ('quarentena\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        # Percorre a pasta sem nunca entrar em atalhos (junctions/symlinks): eles são só removidos
        $stack = New-Object System.Collections.Stack
        $stack.Push($base)
        while ($stack.Count -gt 0) {
            $cur = $stack.Pop()
            foreach ($f in @(Get-ChildItem -LiteralPath $cur -Force -ErrorAction SilentlyContinue)) {
                if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    if ($f.PSIsContainer) { [IO.Directory]::Delete($f.FullName) } else { [IO.File]::Delete($f.FullName) }
                    Write-AstraLog "Segurança: removi um atalho suspeito em $($f.FullName)." 'AVISO'
                    continue
                }
                if ($f.PSIsContainer) {
                    if ($f.FullName -notlike "$base\quarentena*") { $stack.Push($f.FullName) }
                    continue
                }
                $own = $null
                try { $own = (Get-Acl -LiteralPath $f.FullName).GetOwner([Security.Principal.SecurityIdentifier]).Value } catch { }
                if ($own -and $trusted -contains $own) { continue }
                New-Item -ItemType Directory -Path $quar -Force | Out-Null
                Move-Item -LiteralPath $f.FullName -Destination (Join-Path $quar ($f.Name + '.' + [guid]::NewGuid().ToString('N').Substring(0, 6))) -Force
                Write-AstraLog "Segurança: o arquivo $($f.FullName) não foi criado pelo Astra e foi para a quarentena." 'AVISO'
            }
        }
        & icacls.exe $base /setowner '*S-1-5-32-544' /T /C /Q 2>&1 | Out-Null
        & icacls.exe $base /reset /C /Q 2>&1 | Out-Null
        & icacls.exe $base /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' /C /Q 2>&1 | Out-Null
        & icacls.exe (Join-Path $base '*') /reset /T /C /Q 2>&1 | Out-Null
    } catch { Write-AstraLog "Segurança: não consegui proteger a pasta de dados ($($_.Exception.Message))." 'AVISO' }
    foreach ($p in @($base, (Join-Path $base 'logs'))) {
        if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
    }
}

function Write-AstraLog {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('INFO', 'OK', 'AVISO', 'ERRO')][string]$Level = 'INFO'
    )
    $line = '[{0}] {1,-5} {2}' -f (Get-Date -Format 'HH:mm:ss'), $Level, $Message
    try {
        $file = Join-Path (Join-Path (Get-AstraDataPath) 'logs') ('astra-{0}.log' -f (Get-Date -Format 'yyyyMMdd'))
        Add-Content -LiteralPath $file -Value $line -Encoding UTF8
    } catch { }
    # $AstraSync é compartilhado entre a interface e os runspaces de trabalho
    if ($AstraSync -and $AstraSync.LogQueue) { $AstraSync.LogQueue.Enqueue($line) }
    else { Write-Host $line }
}

function Format-AstraSize {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N1} MB' -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return '{0:N0} KB' -f ($Bytes / 1KB) }
    return '{0:N0} B' -f $Bytes
}
# ===== src\core\Registry.ps1 =====
# Astra Cleaner Optimizations - acesso ao registro via .NET (sempre na visão 64 bits)

function Get-AstraRegBase {
    param([Parameter(Mandatory)][string]$Path)
    $parts = $Path -split '\\', 2
    $hive = switch ($parts[0].ToUpperInvariant()) {
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        'HKCR' { [Microsoft.Win32.RegistryHive]::ClassesRoot }
        'HKU'  { [Microsoft.Win32.RegistryHive]::Users }
        default { throw "Hive de registro inválida: $($parts[0])" }
    }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, [Microsoft.Win32.RegistryView]::Registry64)
    $sub = ''
    if ($parts.Count -gt 1) { $sub = $parts[1].Trim('\') }
    return [pscustomobject]@{ Base = $base; SubKey = $sub }
}

function Test-AstraRegKey {
    param([Parameter(Mandatory)][string]$Path)
    $r = Get-AstraRegBase $Path
    try {
        $k = $r.Base.OpenSubKey($r.SubKey, $false)
        if ($k) { $k.Close(); return $true }
        return $false
    } finally { $r.Base.Close() }
}

# Lista as chaves que NÃO existem no caminho (da mais próxima da raiz até a mais profunda).
# Usado para que o desfazer apague apenas as chaves que o Astra criou.
function Get-AstraMissingRegKeys {
    param([Parameter(Mandatory)][string]$Path)
    $parts = $Path -split '\\'
    $missing = New-Object System.Collections.Generic.List[string]
    $current = $parts[0]
    for ($i = 1; $i -lt $parts.Count; $i++) {
        if ($parts[$i] -eq '') { continue }
        $current = "$current\$($parts[$i])"
        if ($missing.Count -gt 0 -or -not (Test-AstraRegKey $current)) { $missing.Add($current) }
    }
    return $missing.ToArray()
}

function ConvertTo-AstraRegData {
    param(
        [Parameter(Mandatory)][Microsoft.Win32.RegistryValueKind]$Kind,
        $Value
    )
    switch ($Kind) {
        'DWord' {
            $n = [int64]$Value
            if ($n -gt [int32]::MaxValue) { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$n), 0) }
            return [int32]$n
        }
        'QWord' { return [int64]$Value }
        'Binary' {
            if ($Value -is [string]) { return [Convert]::FromBase64String($Value) }
            return [byte[]]$Value
        }
        'MultiString' { return [string[]]@($Value) }
        default { if ($null -eq $Value) { return '' } return [string]$Value }
    }
}

# Lê um valor e devolve algo serializável em JSON (Binary vira base64)
function Get-AstraRegValue {
    param([Parameter(Mandatory)][string]$Path, [AllowEmptyString()][string]$Name = '')
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $false)
        if (-not $key) { return [pscustomobject]@{ KeyExists = $false; Exists = $false; Type = $null; Value = $null } }
        try {
            if (@($key.GetValueNames()) -notcontains $Name) {
                return [pscustomobject]@{ KeyExists = $true; Exists = $false; Type = $null; Value = $null }
            }
            $kind = $key.GetValueKind($Name)
            $val = $key.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Binary -and $val) { $val = [Convert]::ToBase64String([byte[]]$val) }
            if ($kind -eq [Microsoft.Win32.RegistryValueKind]::MultiString) { $val = @($val) }
            return [pscustomobject]@{ KeyExists = $true; Exists = $true; Type = [string]$kind; Value = $val }
        } finally { $key.Close() }
    } finally { $r.Base.Close() }
}

function Set-AstraRegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [AllowEmptyString()][string]$Name = '',
        [Parameter(Mandatory)][string]$Type,
        $Value
    )
    $kind = [Microsoft.Win32.RegistryValueKind]$Type
    $data = ConvertTo-AstraRegData -Kind $kind -Value $Value
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.CreateSubKey($r.SubKey, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree)
        try { $key.SetValue($Name, $data, $kind) } finally { $key.Close() }
    } finally { $r.Base.Close() }
}

function Remove-AstraRegValue {
    param([Parameter(Mandatory)][string]$Path, [AllowEmptyString()][string]$Name = '')
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $true)
        if ($key) { try { $key.DeleteValue($Name, $false) } finally { $key.Close() } }
    } finally { $r.Base.Close() }
}

# Remove a chave somente se estiver vazia (sem valores e sem subchaves)
function Remove-AstraRegKeyIfEmpty {
    param([Parameter(Mandatory)][string]$Path)
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $false)
        if (-not $key) { return }
        $empty = ($key.SubKeyCount -eq 0 -and $key.ValueCount -eq 0)
        $key.Close()
        if ($empty) { $r.Base.DeleteSubKey($r.SubKey, $false) }
    } finally { $r.Base.Close() }
}

function Test-AstraRegValueEquals {
    param([Parameter(Mandatory)]$Current, [Parameter(Mandatory)][string]$Type, $Expected)
    if (-not $Current.Exists) { return $false }
    $kind = [Microsoft.Win32.RegistryValueKind]$Type
    $exp = ConvertTo-AstraRegData -Kind $kind -Value $Expected
    $cur = $Current.Value
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::MultiString) { return ((@($cur) -join "`n") -eq (@($exp) -join "`n")) }
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Binary) { return ($cur -eq [Convert]::ToBase64String([byte[]]$exp)) }
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::DWord -or $kind -eq [Microsoft.Win32.RegistryValueKind]::QWord) {
        try { return ([int64]$cur -eq [int64]$exp) } catch { return $false }
    }
    return ([string]$cur -eq [string]$exp)
}
# ===== src\core\System.ps1 =====
# Astra Cleaner Optimizations - serviços, tarefas agendadas, energia, ponto de restauração

# GUIDs como funções para ficarem disponíveis também nos runspaces de trabalho
function Get-AstraPlanGuid { 'b7d1f1c4-6a3e-4c2a-9f5e-a57a0c1ea9e1' }      # plano criado pelo Astra
function Get-AstraUltimateGuid { 'e9a42b02-d5df-448d-aa00-03f14749eb61' }  # Ultimate Performance
function Get-AstraHighPerfGuid { '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' }  # Alto desempenho

# ---------- Serviços ----------
# Lê o tipo de inicialização direto do registro (inclui "Automático (atraso)", que Get-Service não mostra no PS 5.1)
function Get-AstraServiceStartup {
    param([Parameter(Mandatory)][string]$Name)
    $k = "HKLM\SYSTEM\CurrentControlSet\Services\$Name"
    $start = Get-AstraRegValue -Path $k -Name 'Start'
    if (-not $start.Exists) { return $null }   # serviço não existe nesta máquina
    $delayed = Get-AstraRegValue -Path $k -Name 'DelayedAutostart'
    switch ([int]$start.Value) {
        0 { return 'Boot' }
        1 { return 'System' }
        2 { if ($delayed.Exists -and [int]$delayed.Value -eq 1) { return 'AutomaticDelayed' } return 'Automatic' }
        3 { return 'Manual' }
        4 { return 'Disabled' }
    }
    return $null
}

function Set-AstraServiceStartup {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Startup)
    $map = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand'; Disabled = 'disabled' }
    if (-not $map.ContainsKey($Startup)) { throw "Tipo de inicialização não suportado: $Startup" }
    $out = & sc.exe config $Name start= $map[$Startup] 2>&1
    if ($LASTEXITCODE -ne 0) { throw "sc.exe config $Name falhou: $out" }
    if ($Startup -eq 'Disabled') { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue }
}

# ---------- Tarefas agendadas ----------
function Get-AstraTaskState {
    param([Parameter(Mandatory)][string]$TaskPath, [Parameter(Mandatory)][string]$TaskName)
    $t = Get-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $t) { return $null }
    return [string]$t.State
}

# ---------- Plano de energia ----------
function Get-AstraActivePowerPlan {
    $out = (& powercfg.exe /getactivescheme) -join ' '
    if ($out -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { return $Matches[1].ToLowerInvariant() }
    return $null
}

function Test-AstraPowerPlanExists {
    param([Parameter(Mandatory)][string]$Guid)
    $list = (& powercfg.exe /list) -join "`n"
    return ($list -match [regex]::Escape($Guid))
}

function Enable-AstraPowerPlan {
    if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
        & powercfg.exe -duplicatescheme (Get-AstraUltimateGuid) (Get-AstraPlanGuid) | Out-Null
        if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
            # Algumas edições/notebooks não têm o Ultimate: usa Alto desempenho como base
            & powercfg.exe -duplicatescheme (Get-AstraHighPerfGuid) (Get-AstraPlanGuid) | Out-Null
        }
        if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
            throw 'Não foi possível criar o plano de energia (o Windows pode estar usando Modern Standby).'
        }
        & powercfg.exe -changename (Get-AstraPlanGuid) 'Astra Desempenho Máximo' 'Criado pelo Astra Cleaner Optimizations' | Out-Null
    }
    & powercfg.exe -setactive (Get-AstraPlanGuid) | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'powercfg -setactive falhou.' }
}

function Restore-AstraPowerPlan {
    param([string]$OriginalGuid)
    if ($OriginalGuid -and (Test-AstraPowerPlanExists $OriginalGuid)) { & powercfg.exe -setactive $OriginalGuid | Out-Null }
    else { & powercfg.exe -setactive '381b4222-f694-41f0-9685-ff5bb260df2e' | Out-Null }  # Equilibrado
    if (Test-AstraPowerPlanExists (Get-AstraPlanGuid)) { & powercfg.exe -delete (Get-AstraPlanGuid) | Out-Null }
}

# ---------- Hibernação ----------
function Get-AstraHibernateEnabled {
    $v = Get-AstraRegValue -Path 'HKLM\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled'
    if (-not $v.Exists) { return $true }
    return ([int]$v.Value -ne 0)
}

function Set-AstraHibernate {
    param([bool]$Enabled)
    $arg = if ($Enabled) { 'on' } else { 'off' }
    & powercfg.exe /hibernate $arg | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg /hibernate $arg falhou." }
}

# ---------- Ponto de restauração ----------
function New-AstraRestorePoint {
    param([string]$Description = 'Astra Cleaner - antes das otimizações')
    if (-not (Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue)) {
        Write-AstraLog 'Ponto de restauração indisponível nesta versão do PowerShell (use o Windows PowerShell 5.1).' 'AVISO'
        return $false
    }
    $freqPath = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $old = Get-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency'
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        # O Windows só permite 1 ponto a cada 24h; liberamos temporariamente e restauramos depois
        Set-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' -Type DWord -Value 0
        Checkpoint-Computer -Description $Description -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Write-AstraLog 'Ponto de restauração criado.' 'OK'
        return $true
    } catch {
        Write-AstraLog "Não foi possível criar o ponto de restauração: $($_.Exception.Message)" 'AVISO'
        return $false
    } finally {
        if ($old.Exists) { Set-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' -Type $old.Type -Value $old.Value }
        else { Remove-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' }
    }
}

function Get-AstraSystemInfo {
    $info = @{ Os = '--'; Cpu = '--'; Gpu = '--'; RamGb = 0; Plan = '--' }
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $info.Os = '{0} (build {1})' -f ($os.Caption -replace '^Microsoft\s+', ''), $os.BuildNumber
        $info.RamGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    } catch { }
    try { $info.Cpu = ((Get-CimInstance Win32_Processor | Select-Object -First 1).Name -replace '\s+', ' ').Trim() } catch { }
    try {
        $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic Display|Remote|Virtual' } | ForEach-Object { $_.Name })
        if ($gpus.Count) { $info.Gpu = $gpus -join ' + ' }
    } catch { }
    try {
        $out = (& powercfg.exe /getactivescheme) -join ' '
        if ($out -match '\(([^)]+)\)\s*$') { $info.Plan = $Matches[1].Trim() }
    } catch { }
    return $info
}

# Estatísticas acumuladas (espaço liberado)
function Get-AstraStats {
    $path = Join-Path (Get-AstraDataPath) 'stats.json'
    if (Test-Path -LiteralPath $path) {
        try { $o = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json; return @{ TotalFreed = [int64]$o.totalFreed; LastClean = [string]$o.lastClean } } catch { }
    }
    return @{ TotalFreed = [int64]0; LastClean = '' }
}

function Add-AstraFreed {
    param([int64]$Bytes)
    $st = Get-AstraStats
    $obj = [pscustomobject]@{ totalFreed = $st.TotalFreed + $Bytes; lastClean = (Get-Date).ToString('s') }
    $path = Join-Path (Get-AstraDataPath) 'stats.json'
    [System.IO.File]::WriteAllText($path, (ConvertTo-Json $obj), (New-Object System.Text.UTF8Encoding($false)))
}

# ---------- Timers de boot (bcdedit) ----------
function Get-AstraBcdTimers {
    $found = [ordered]@{}
    try {
        $out = & bcdedit.exe /enum '{current}' 2>$null
        foreach ($l in @($out)) {
            if ($l -match '^\s*(useplatformclock|disabledynamictick|useplatformtick|tscsyncpolicy)\s+(\S+)') { $found[$Matches[1].ToLowerInvariant()] = $Matches[2] }
        }
    } catch { }
    return $found
}

function Clear-AstraBcdTimers {
    foreach ($k in @((Get-AstraBcdTimers).Keys)) {
        & bcdedit.exe /deletevalue '{current}' $k | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "bcdedit /deletevalue $k falhou." }
    }
}

function Restore-AstraBcdTimers {
    param($Saved)
    if (-not $Saved) { return }
    foreach ($p in $Saved.PSObject.Properties) {
        $v = [string]$p.Value
        if ($p.Name -ne 'tscsyncpolicy') {
            $v = if ($v -match '^(Yes|Sim|On|True|1)$') { 'true' } else { 'false' }
        }
        & bcdedit.exe /set '{current}' $p.Name $v | Out-Null
    }
}

# ---------- TCP auto-tuning ----------
function Get-AstraTcpAutoTuning {
    try { return [string](Get-NetTCPSetting -SettingName Internet -ErrorAction Stop | Select-Object -First 1).AutoTuningLevelLocal } catch { return $null }
}

function Set-AstraTcpAutoTuning {
    param([Parameter(Mandatory)][string]$Level)
    & netsh.exe int tcp set global "autotuninglevel=$($Level.ToLowerInvariant())" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "netsh autotuninglevel=$Level falhou." }
}

# ---------- Compressão de memória ----------
function Get-AstraMemoryCompression {
    try { return [bool](Get-MMAgent -ErrorAction Stop).MemoryCompression } catch { return $null }
}

# ---------- Armazenamento reservado ----------
function Get-AstraReservedStorage {
    try { return [string](Get-WindowsReservedStorageState -ErrorAction Stop).ReservedStorageState } catch { return $null }
}

function Set-AstraReservedStorage {
    param([Parameter(Mandatory)][ValidateSet('Enabled', 'Disabled')][string]$State)
    try { Set-WindowsReservedStorageState -State $State -ErrorAction Stop | Out-Null }
    catch {
        $out = & dism.exe /Online /Set-ReservedStorageState /State:$State /NoRestart 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível alterar o armazenamento reservado (pode haver uma atualização em andamento): $out" }
    }
}

# ---------- Microsoft Defender ----------
function Get-AstraTamperProtection {
    try { return [bool](Get-MpComputerStatus -ErrorAction Stop).IsTamperProtected } catch { return $false }
}

function Get-AstraDefenderRealtimeOff {
    try { return [bool](Get-MpPreference -ErrorAction Stop).DisableRealtimeMonitoring } catch { return $null }
}

function Set-AstraDefenderRealtimeOff {
    param([bool]$Off)
    try { Set-MpPreference -DisableRealtimeMonitoring $Off -ErrorAction Stop }
    catch { Write-AstraLog "  Defender: $($_.Exception.Message)" 'AVISO' }
}
# ===== src\core\Tweaks.ps1 =====
# Astra Cleaner Optimizations - motor de tweaks com snapshot do estado REAL anterior
#
# Diferente de ferramentas que "desfazem" voltando ao padrão do Windows, o Astra grava
# em %ProgramData%\AstraCleaner\state.json o valor que existia no SEU PC antes de aplicar
# (incluindo "o valor não existia" e "a chave não existia"), e o desfazer restaura isso.

function Get-AstraStatePath { Join-Path (Get-AstraDataPath) 'state.json' }

function Get-AstraState {
    $path = Get-AstraStatePath
    if (Test-Path -LiteralPath $path) {
        try {
            $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8
            $obj = $raw | ConvertFrom-Json
            return [pscustomobject]@{ version = 1; applied = @($obj.applied | Where-Object { $_ }) }
        } catch {
            $bak = "$path.corrompido-$(Get-Date -Format yyyyMMddHHmmss)"
            Copy-Item -LiteralPath $path -Destination $bak -Force
            Write-AstraLog "state.json ilegível; cópia salva em $bak" 'AVISO'
        }
    }
    return [pscustomobject]@{ version = 1; applied = @() }
}

function Save-AstraState {
    param([Parameter(Mandatory)]$State)
    $path = Get-AstraStatePath
    $tmp = "$path.tmp"
    $json = ConvertTo-Json -InputObject $State -Depth 12
    [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::Copy($tmp, $path, $true)
    [System.IO.File]::Delete($tmp)
}

function Get-AstraTweakConfig {
    param([Parameter(Mandatory)][string]$Json)
    $cfg = $Json | ConvertFrom-Json
    return @($cfg.tweaks)
}

# Captura o estado atual de tudo o que o tweak vai mexer
function Get-AstraTweakSnapshot {
    param([Parameter(Mandatory)]$Tweak)
    $snap = [ordered]@{ registry = @(); services = @(); tasks = @(); powerplan = $null; hibernate = $null }

    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        $cur = Get-AstraRegValue -Path $r.path -Name ([string]$r.name)
        $snap.registry += [pscustomobject]@{
            path        = $r.path
            name        = [string]$r.name
            exists      = $cur.Exists
            type        = $cur.Type
            value       = $cur.Value
            createdKeys = @(Get-AstraMissingRegKeys -Path $r.path)
        }
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $snap.services += [pscustomobject]@{ name = $s.name; startup = (Get-AstraServiceStartup -Name $s.name) }
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        $snap.tasks += [pscustomobject]@{ path = $t.path; name = $t.name; state = (Get-AstraTaskState -TaskPath $t.path -TaskName $t.name) }
    }
    switch ($Tweak.special) {
        'powerplan'   { $snap.powerplan = Get-AstraActivePowerPlan }
        'hibernation' { $snap.hibernate = Get-AstraHibernateEnabled }
        'bcd-timers'  { $snap.bcd = [pscustomobject](Get-AstraBcdTimers) }
        'tcp-autotuning' { $snap.tcp = Get-AstraTcpAutoTuning }
        'memory-compression' { $snap.mmc = Get-AstraMemoryCompression }
        'reserved-storage' { $snap.reserved = Get-AstraReservedStorage }
        'defender-realtime' { $snap.defrt = Get-AstraDefenderRealtimeOff }
        'usb-power' { $snap.usbpower = Get-AstraUsbPowerState }
    }
    return [pscustomobject]$snap
}

function Invoke-AstraTweak {
    param([Parameter(Mandatory)]$Tweak)
    if ($Tweak.precheck -eq 'tamper' -and (Get-AstraTamperProtection)) {
        Write-AstraLog "$($Tweak.name): a Proteção contra Adulteração está ligada e bloqueia essa mudança. Abrindo Segurança do Windows: desligue 'Proteção contra adulteração' e tente de novo." 'ERRO'
        try { Start-Process 'windowsdefender://threatsettings' } catch { }
        return $false
    }
    $state = Get-AstraState
    $existing = @($state.applied | Where-Object { $_.id -eq $Tweak.id })

    # Só tira snapshot na primeira aplicação: reaplicar não pode sobrescrever o estado original
    if ($existing.Count -eq 0) {
        $snapshot = Get-AstraTweakSnapshot -Tweak $Tweak
        $entry = [pscustomobject]@{ id = $Tweak.id; name = $Tweak.name; appliedAt = (Get-Date).ToString('s'); original = $snapshot }
        $state.applied = @($state.applied) + $entry
        Save-AstraState -State $state   # salva ANTES de mudar qualquer coisa
    }

    $errors = 0
    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        try {
            if ($r.delete) { Remove-AstraRegValue -Path $r.path -Name ([string]$r.name) }
            else { Set-AstraRegValue -Path $r.path -Name ([string]$r.name) -Type $r.type -Value $r.value }
        } catch { $errors++; Write-AstraLog "  Registro $($r.path)\$($r.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $curStart = Get-AstraServiceStartup -Name $s.name
        if ($null -eq $curStart) { Write-AstraLog "  Serviço $($s.name) não existe neste PC, ignorado."; continue }
        if ($s.onlyIfDisabled -and $curStart -ne 'Disabled') { continue }
        try { Set-AstraServiceStartup -Name $s.name -Startup $s.startup }
        catch { $errors++; Write-AstraLog "  Serviço $($s.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        if ($null -eq (Get-AstraTaskState -TaskPath $t.path -TaskName $t.name)) { continue }
        try { Disable-ScheduledTask -TaskPath $t.path -TaskName $t.name -ErrorAction Stop | Out-Null }
        catch { $errors++; Write-AstraLog "  Tarefa $($t.path)$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    try {
        switch ($Tweak.special) {
            'powerplan'   { Enable-AstraPowerPlan }
            'hibernation' { Set-AstraHibernate -Enabled $false }
            'bcd-timers'  { Clear-AstraBcdTimers }
            'tcp-autotuning' { Set-AstraTcpAutoTuning -Level 'Normal' }
            'memory-compression' { Enable-MMAgent -MemoryCompression -ErrorAction Stop }
            'reserved-storage' { Set-AstraReservedStorage -State Disabled }
            'defender-realtime' { Set-AstraDefenderRealtimeOff -Off $true }
            'usb-power' { Set-AstraUsbPower -Off $true }
        }
    } catch { $errors++; Write-AstraLog "  $($_.Exception.Message)" 'ERRO' }

    if ($errors -eq 0) { Write-AstraLog "Aplicado: $($Tweak.name)" 'OK' }
    else { Write-AstraLog "Aplicado com $errors erro(s): $($Tweak.name)" 'AVISO' }
    return ($errors -eq 0)
}

function Undo-AstraTweak {
    param([Parameter(Mandatory)][string]$Id)
    $state = Get-AstraState
    $entry = @($state.applied | Where-Object { $_.id -eq $Id }) | Select-Object -First 1
    if (-not $entry) { Write-AstraLog "Nada para desfazer em '$Id' (não foi aplicado pelo Astra)." 'AVISO'; return $false }
    $o = $entry.original
    $errors = 0

    $regs = @($o.registry | Where-Object { $_ })
    [array]::Reverse($regs)
    foreach ($r in $regs) {
        try {
            if ($r.exists) { Set-AstraRegValue -Path $r.path -Name ([string]$r.name) -Type $r.type -Value $r.value }
            else { Remove-AstraRegValue -Path $r.path -Name ([string]$r.name) }
        } catch { $errors++; Write-AstraLog "  Registro $($r.path)\$($r.name): $($_.Exception.Message)" 'ERRO' }
    }
    # Apaga só as chaves que o Astra criou, da mais profunda para a mais rasa, e só se estiverem vazias
    $created = @($regs | ForEach-Object { @($_.createdKeys) } | Where-Object { $_ } | Sort-Object -Unique | Sort-Object { $_.Length } -Descending)
    foreach ($k in $created) { try { Remove-AstraRegKeyIfEmpty -Path $k } catch { } }

    foreach ($s in @($o.services | Where-Object { $_ })) {
        if (-not $s.startup -or $s.startup -in @('Boot', 'System')) { continue }
        try { Set-AstraServiceStartup -Name $s.name -Startup $s.startup }
        catch { $errors++; Write-AstraLog "  Serviço $($s.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($t in @($o.tasks | Where-Object { $_ })) {
        if (-not $t.state -or $t.state -eq 'Disabled') { continue }
        try { Enable-ScheduledTask -TaskPath $t.path -TaskName $t.name -ErrorAction Stop | Out-Null }
        catch { $errors++; Write-AstraLog "  Tarefa $($t.path)$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    try {
        if ($o.PSObject.Properties['powerplan'] -and $null -ne $o.powerplan) { Restore-AstraPowerPlan -OriginalGuid $o.powerplan }
        if ($o.PSObject.Properties['hibernate'] -and $null -ne $o.hibernate -and [bool]$o.hibernate) { Set-AstraHibernate -Enabled $true }
        if ($o.PSObject.Properties['bcd'] -and $o.bcd) { Restore-AstraBcdTimers -Saved $o.bcd }
        if ($o.PSObject.Properties['tcp'] -and $o.tcp -and $o.tcp -ne 'Normal') { Set-AstraTcpAutoTuning -Level $o.tcp }
        if ($o.PSObject.Properties['mmc'] -and $o.mmc -eq $false) { Disable-MMAgent -MemoryCompression -ErrorAction Stop }
        if ($o.PSObject.Properties['reserved'] -and $o.reserved -eq 'Enabled') { Set-AstraReservedStorage -State Enabled }
        if ($o.PSObject.Properties['defrt'] -and $o.defrt -eq $false) { Set-AstraDefenderRealtimeOff -Off $false }
        if ($o.PSObject.Properties['usbpower'] -and $o.usbpower) { Set-AstraUsbPower -Off $false -Saved $o.usbpower }
    } catch { $errors++; Write-AstraLog "  $($_.Exception.Message)" 'ERRO' }

    $state.applied = @($state.applied | Where-Object { $_.id -ne $Id })
    Save-AstraState -State $state
    if ($errors -eq 0) { Write-AstraLog "Desfeito (estado anterior restaurado): $($entry.name)" 'OK' }
    else { Write-AstraLog "Desfeito com $errors erro(s): $($entry.name)" 'AVISO' }
    return ($errors -eq 0)
}

# Verifica se o PC já está no estado que o tweak define
function Test-AstraTweak {
    param([Parameter(Mandatory)]$Tweak)
    if ($Tweak.fix) { return (-not (Test-AstraFixProblem -Tweak $Tweak)) }
    $checked = 0
    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        $cur = Get-AstraRegValue -Path $r.path -Name ([string]$r.name)
        if (-not (Test-AstraRegValueEquals -Current $cur -Type $r.type -Expected $r.value)) { return $false }
        $checked++
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $cur = Get-AstraServiceStartup -Name $s.name
        if ($null -eq $cur) { continue }
        if ($cur -ne $s.startup) { return $false }
        $checked++
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        $cur = Get-AstraTaskState -TaskPath $t.path -TaskName $t.name
        if ($null -eq $cur) { continue }
        if ($cur -ne 'Disabled') { return $false }
        $checked++
    }
    switch ($Tweak.special) {
        'powerplan'   { if ((Get-AstraActivePowerPlan) -ne (Get-AstraPlanGuid)) { return $false }; $checked++ }
        'hibernation' { if (Get-AstraHibernateEnabled) { return $false }; $checked++ }
        'reserved-storage' { if ((Get-AstraReservedStorage) -ne 'Disabled') { return $false }; $checked++ }
        'usb-power' { if (-not (Test-AstraUsbPowerOff)) { return $false }; $checked++ }
    }
    return ($checked -gt 0)
}

# Para correções: verdadeiro se o problema descrito em fix.detect está presente no PC
function Test-AstraFixProblem {
    param([Parameter(Mandatory)]$Tweak)
    foreach ($d in @($Tweak.fix.detect | Where-Object { $_ })) {
        switch ($d.type) {
            'reg' {
                $v = Get-AstraRegValue -Path $d.path -Name ([string]$d.name)
                if ($v.Exists -and ([string]$v.Value -eq [string]$d.equals)) { return $true }
            }
            'regEmpty' {
                $v = Get-AstraRegValue -Path $d.path -Name ([string]$d.name)
                if ($v.Exists -and ((@($v.Value) -join '').Trim() -eq '')) { return $true }
            }
            'service' {
                if ((Get-AstraServiceStartup -Name $d.name) -eq $d.startup) { return $true }
            }
            'special' {
                switch ($d.id) {
                    'bcd-timers' { if (@((Get-AstraBcdTimers).Keys).Count -gt 0) { return $true } }
                    'tcp-autotuning' { if ((Get-AstraTcpAutoTuning) -in @('Disabled', 'HighlyRestricted', 'Restricted')) { return $true } }
                    'memory-compression' { if ((Get-AstraMemoryCompression) -eq $false) { return $true } }
                }
            }
        }
    }
    return $false
}
# ===== src\core\Cleanup.ps1 =====
# Astra Cleaner Optimizations - limpeza de arquivos temporários e caches

function Get-AstraCleanupTargets {
    $local = $env:LOCALAPPDATA
    $win = $env:windir
    return @(
        [pscustomobject]@{ Id = 'user-temp';  Name = 'Temporários do usuário';        Default = $true;  Desc = '%TEMP%: arquivos temporários de programas e instaladores.'; Folders = @($env:TEMP); Files = @() }
        [pscustomobject]@{ Id = 'win-temp';   Name = 'Temporários do Windows';        Default = $true;  Desc = 'C:\Windows\Temp.'; Folders = @("$win\Temp"); Files = @() }
        [pscustomobject]@{ Id = 'wu-cache';   Name = 'Cache do Windows Update';       Default = $true;  Desc = 'Downloads de atualizações já instaladas (SoftwareDistribution\Download).'; Folders = @("$win\SoftwareDistribution\Download"); Files = @() }
        [pscustomobject]@{ Id = 'do-cache';   Name = 'Cache de Otimização de Entrega'; Default = $true; Desc = 'Pacotes de atualização compartilhados P2P.'; Folders = @("$win\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache"); Files = @() }
        [pscustomobject]@{ Id = 'thumbs';     Name = 'Cache de miniaturas';           Default = $true;  Desc = 'Miniaturas de imagens/vídeos do Explorer (são recriadas sozinhas).'; Folders = @(); Files = @("$local\Microsoft\Windows\Explorer\thumbcache_*.db", "$local\Microsoft\Windows\Explorer\iconcache_*.db") }
        [pscustomobject]@{ Id = 'crash';      Name = 'Despejos de memória e relatórios de erro'; Default = $true; Desc = 'Crash dumps e relatórios do WER.'; Folders = @("$local\CrashDumps", "$win\Minidump", "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"); Files = @("$win\MEMORY.DMP") }
        [pscustomobject]@{ Id = 'browsers';   Name = 'Cache de navegadores (Chrome, Edge, Brave)'; Default = $false; Desc = 'Só limpa navegadores fechados. Não apaga senhas, histórico nem cookies.'; Folders = @("$local\Google\Chrome\User Data\*\Cache\Cache_Data", "$local\Google\Chrome\User Data\*\Code Cache", "$local\Microsoft\Edge\User Data\*\Cache\Cache_Data", "$local\Microsoft\Edge\User Data\*\Code Cache", "$local\BraveSoftware\Brave-Browser\User Data\*\Cache\Cache_Data"); Files = @() }
        [pscustomobject]@{ Id = 'shaders';    Name = 'Cache de shaders (NVIDIA, AMD, DirectX, Steam)'; Default = $false; Desc = 'Apaga shaders compilados antigos. Resolve travadinhas depois de atualizar o driver. Os jogos recompilam na primeira vez que abrirem (o primeiro carregamento fica mais lento).'; Folders = @("$local\NVIDIA\DXCache", "$local\NVIDIA\GLCache", "$($local)Low\NVIDIA\PerDriverVersion\DXCache", "$($local)Low\NVIDIA\PerDriverVersion\GLCache", "$local\D3DSCache", "$local\AMD\DxCache", "$local\AMD\DxcCache", "$local\AMD\GLCache", "$local\AMD\VkCache", "$local\Intel\ShaderCache") + @(Get-AstraSteamCommon | Where-Object { $_ -match 'steamapps\\common$' } | ForEach-Object { Join-Path (Split-Path -Parent $_) 'shadercache' }); Files = @() }
        [pscustomobject]@{ Id = 'recycle';    Name = 'Lixeira';                       Default = $false; Desc = 'Esvazia a Lixeira de todas as unidades.'; Folders = @(); Files = @() }
        [pscustomobject]@{ Id = 'winsxs';     Name = 'Componentes antigos do Windows (WinSxS)'; Default = $false; Desc = 'DISM /StartComponentCleanup. Pode levar de 5 a 20 minutos. Tamanho não é estimado.'; Folders = @(); Files = @() }
    )
}

# Expande curingas (*) e devolve somente caminhos existentes
function Resolve-AstraPaths {
    param([string[]]$Patterns)
    foreach ($p in @($Patterns | Where-Object { $_ })) {
        if ($p.Contains('*')) { Resolve-Path -Path $p -ErrorAction SilentlyContinue | ForEach-Object { $_.ProviderPath } }
        elseif (Test-Path -LiteralPath $p) { $p }
    }
}

# Enumera arquivos sem seguir junções/links simbólicos (evita sair da pasta-alvo)
function Get-AstraFilesSafe {
    param([Parameter(Mandatory)][string]$Root)
    $result = New-Object System.Collections.Generic.List[System.IO.FileInfo]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $dir = New-Object System.IO.DirectoryInfo($stack.Pop())
        try { foreach ($f in $dir.GetFiles()) { $result.Add($f) } } catch { }
        try {
            foreach ($d in $dir.GetDirectories()) {
                if (-not ($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $stack.Push($d.FullName) }
            }
        } catch { }
    }
    return $result
}

function Get-AstraRecycleBinSize {
    try {
        $shell = New-Object -ComObject Shell.Application
        $sum = [int64]0
        foreach ($i in $shell.NameSpace(10).Items()) { $sum += [int64]$i.ExtendedProperty('Size') }
        return $sum
    } catch { return [int64]0 }
}

function Measure-AstraCleanupTarget {
    param([Parameter(Mandatory)]$Target)
    if ($Target.Id -eq 'recycle') { return Get-AstraRecycleBinSize }
    $sum = [int64]0
    foreach ($folder in @(Resolve-AstraPaths $Target.Folders)) {
        foreach ($f in (Get-AstraFilesSafe -Root $folder)) { $sum += $f.Length }
    }
    foreach ($file in @(Resolve-AstraPaths $Target.Files)) {
        try { $sum += (New-Object System.IO.FileInfo($file)).Length } catch { }
    }
    return $sum
}

function Remove-AstraFileSafe {
    param([Parameter(Mandatory)][System.IO.FileInfo]$File)
    try {
        $len = $File.Length
        if ($File.IsReadOnly) { $File.IsReadOnly = $false }
        $File.Delete()
        return $len
    } catch { return [int64]0 }   # arquivo em uso: ignorado
}

function Clear-AstraFolderContents {
    param([Parameter(Mandatory)][string]$Root)
    $freed = [int64]0
    foreach ($f in (Get-AstraFilesSafe -Root $Root)) { $freed += Remove-AstraFileSafe -File $f }
    # Remove subpastas vazias (mais profundas primeiro). Directory.Delete sem recursão falha se não estiver vazia.
    $dirs = New-Object System.Collections.Generic.List[string]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        try {
            foreach ($s in (New-Object System.IO.DirectoryInfo($d)).GetDirectories()) {
                $dirs.Add($s.FullName)
                if (-not ($s.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $stack.Push($s.FullName) }
            }
        } catch { }
    }
    foreach ($d in ($dirs | Sort-Object { $_.Length } -Descending)) {
        try { [System.IO.Directory]::Delete($d, $false) } catch { }
    }
    return $freed
}

function Invoke-AstraCleanupTarget {
    param([Parameter(Mandatory)]$Target)
    $freed = [int64]0
    switch ($Target.Id) {
        'recycle' {
            $before = Get-AstraRecycleBinSize
            try { Clear-RecycleBin -Force -ErrorAction Stop | Out-Null } catch { }
            $freed = [math]::Max(0, $before - (Get-AstraRecycleBinSize))
            Write-AstraLog "Lixeira esvaziada: $(Format-AstraSize $freed)" 'OK'
            return $freed
        }
        'winsxs' {
            Write-AstraLog 'Executando DISM /StartComponentCleanup (pode demorar)...'
            $p = Start-Process -FilePath "$env:windir\System32\dism.exe" -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup', '/NoRestart' -WindowStyle Hidden -Wait -PassThru
            if ($p.ExitCode -eq 0) { Write-AstraLog 'Limpeza de componentes concluída.' 'OK' }
            else { Write-AstraLog "DISM terminou com código $($p.ExitCode)." 'AVISO' }
            return [int64]0
        }
        'browsers' {
            $open = @(Get-Process -Name chrome, msedge, brave -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name -Unique)
            if ($open.Count -gt 0) {
                Write-AstraLog "Navegador aberto ($($open -join ', ')): feche-o para limpar o cache. Pulando." 'AVISO'
                return [int64]0
            }
        }
    }

    $restart = @()
    if ($Target.Id -eq 'wu-cache') {
        foreach ($svc in 'wuauserv', 'bits') {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($s -and $s.Status -eq 'Running') { Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue | Out-Null; $restart += $svc }
        }
    }
    if ($Target.Id -eq 'do-cache' -and (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue)) {
        $before = Measure-AstraCleanupTarget -Target $Target
        try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null } catch { }
        $freed += [math]::Max(0, $before - (Measure-AstraCleanupTarget -Target $Target))
    }

    try {
        foreach ($folder in @(Resolve-AstraPaths $Target.Folders)) { $freed += Clear-AstraFolderContents -Root $folder }
        foreach ($file in @(Resolve-AstraPaths $Target.Files)) { $freed += Remove-AstraFileSafe -File (New-Object System.IO.FileInfo($file)) }
    } finally {
        foreach ($svc in $restart) { Start-Service -Name $svc -ErrorAction SilentlyContinue | Out-Null }
    }
    Write-AstraLog "$($Target.Name): $(Format-AstraSize $freed) liberados" 'OK'
    return $freed
}
# ===== src\core\Diagnostics.ps1 =====
# Astra Cleaner Optimizations - diagnóstico do sistema e recomendações personalizadas
# Tudo é lido localmente (CIM/WMI, registro, Storage, Event Log). Nada é enviado para fora.

# Desligamentos que você já viu (para o Diagnóstico não ficar avisando dos mesmos)
function Get-AstraShutdownAck {
    $p = Join-Path (Get-AstraDataPath) 'shutdown-ack.json'
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    try { return [datetime]::Parse((Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json).until) } catch { return $null }
}

function Set-AstraShutdownAck {
    $p = Join-Path (Get-AstraDataPath) 'shutdown-ack.json'
    (@{ until = (Get-Date).ToString('o') } | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8
}

function New-AstraFinding {
    param(
        [string]$Id, [ValidateSet('alta', 'media', 'baixa', 'info')][string]$Severity,
        [string]$Title, [string]$Reason,
        [ValidateSet('tweak', 'undo', 'clean', 'run', 'page', 'analyze', 'none')][string]$Action = 'none',
        [string]$Target = '', [string]$ActionLabel = '', [switch]$Harmful
    )
    return @{ Id = $Id; Severity = $Severity; Title = $Title; Reason = $Reason; Action = $Action; Target = $Target; ActionLabel = $ActionLabel; Harmful = [bool]$Harmful }
}

function Get-AstraSystemDiskInfo {
    $r = @{ Media = 'Desconhecido'; Bus = ''; Model = '' }
    try {
        $letter = $env:SystemDrive.TrimEnd(':')
        $part = Get-Partition -DriveLetter $letter -ErrorAction Stop | Select-Object -First 1
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if ($pd) {
            $r.Media = [string]$pd.MediaType
            $r.Bus = [string]$pd.BusType
            $r.Model = [string]$pd.FriendlyName
            if ($r.Media -notin @('SSD', 'HDD')) {
                if ($r.Bus -eq 'NVMe' -or $r.Model -match 'SSD|NVMe') { $r.Media = 'SSD' } else { $r.Media = 'Desconhecido' }
            }
        }
    } catch { }
    return $r
}

function Test-AstraIsLaptop {
    try {
        if (@(Get-CimInstance Win32_Battery -ErrorAction Stop).Count -gt 0) { return $true }
        $types = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes)
        foreach ($t in $types) { if ([int]$t -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32) { return $true } }
    } catch { }
    return $false
}

function Get-AstraStartupItems {
    $items = @()
    $approvedKeys = @(
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
    )
    try {
        foreach ($s in (Get-CimInstance Win32_StartupCommand -ErrorAction Stop)) {
            $disabled = $false
            foreach ($k in $approvedKeys) {
                foreach ($n in @($s.Name, "$($s.Name).lnk")) {
                    $v = Get-AstraRegValue -Path $k -Name $n
                    if ($v.Exists -and $v.Type -eq 'Binary' -and $v.Value) {
                        $bytes = [Convert]::FromBase64String($v.Value)
                        if ($bytes.Length -gt 0 -and ($bytes[0] -band 1) -eq 1) { $disabled = $true }
                    }
                }
            }
            if (-not $disabled -and $items -notcontains $s.Name) { $items += [string]$s.Name }
        }
    } catch { }
    return , $items
}

function Get-AstraAntivirusState {
    # Retorna: 'ok', 'off' (instalado mas desligado), 'none' (nenhum), 'unknown'
    try {
        $avs = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop)
        if ($avs.Count -eq 0) { return @{ State = 'none'; Names = '' } }
        $on = @($avs | Where-Object { ([int]$_.productState -band 0x1000) -ne 0 })
        $names = ($avs | ForEach-Object { $_.displayName }) -join ', '
        if ($on.Count -gt 0) { return @{ State = 'ok'; Names = (($on | ForEach-Object { $_.displayName }) -join ', ') } }
        return @{ State = 'off'; Names = $names }
    } catch { return @{ State = 'unknown'; Names = '' } }
}

function Get-AstraGpuSupportsHags {
    param([string]$Name)
    if ($Name -match 'NVIDIA' -and $Name -match 'GTX\s?(10|16)\d{2}|RTX') { return $true }
    if ($Name -match 'AMD|Radeon' -and $Name -match 'RX\s?[5-9]\d{3}') { return $true }
    if ($Name -match 'Intel' -and $Name -match 'Arc') { return $true }
    return $false
}

function Get-AstraBrokenInstallerCache {
    # Programas cuja cópia do instalador em C:\Windows\Installer sumiu.
    # Sem ela, atualizar, reparar ou remover o programa falha (erros 1612/1714).
    $out = New-Object System.Collections.Generic.List[object]
    try {
        $root = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\UserData\S-1-5-18\Products', $false)
        if (-not $root) { return @() }
        try {
            foreach ($code in $root.GetSubKeyNames()) {
                $ip = $root.OpenSubKey("$code\InstallProperties", $false)
                if (-not $ip) { continue }
                try {
                    $name = [string]$ip.GetValue('DisplayName')
                    $pkg = [string]$ip.GetValue('LocalPackage')
                    if (-not $name -or -not $pkg) { continue }
                    if (-not (Test-Path -LiteralPath $pkg)) { $out.Add(@{ Name = $name; Package = $pkg }) }
                } finally { $ip.Close() }
            }
        } finally { $root.Close() }
    } catch { }
    return @($out)
}

function Invoke-AstraDiagnostics {
    param([Parameter(Mandatory)]$Tweaks)
    $f = New-Object System.Collections.Generic.List[object]
    $ok = New-Object System.Collections.Generic.List[string]
    $covered = New-Object System.Collections.Generic.HashSet[string]

    Write-AstraLog 'Diagnóstico: lendo status das otimizações...'
    $st = @{}
    foreach ($t in $Tweaks) { try { $st[$t.id] = [bool](Test-AstraTweak -Tweak $t) } catch { $st[$t.id] = $false } }
    $tw = @{}
    foreach ($t in $Tweaks) { $tw[$t.id] = $t }
    # Recomenda uma otimização só se ela existe e ainda não está ativa
    $addTweak = {
        param($Id, $Sev, $Title, $Reason)
        [void]$covered.Add($Id)
        if ($tw.ContainsKey($Id) -and -not $st[$Id]) { $f.Add((New-AstraFinding -Id $Id -Severity $Sev -Title $Title -Reason $Reason -Action tweak -Target $Id -ActionLabel 'Aplicar')) }
    }

    Write-AstraLog 'Diagnóstico: analisando hardware...'
    $os = Get-CimInstance Win32_OperatingSystem
    $build = [int]$os.BuildNumber
    $isWin11 = $build -ge 22000
    $cv = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $display = (Get-AstraRegValue -Path $cv -Name 'DisplayVersion').Value
    $edition = (Get-AstraRegValue -Path $cv -Name 'EditionID').Value
    $winName = if ($isWin11) { 'Windows 11' } else { 'Windows 10' }
    $ramGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $laptop = Test-AstraIsLaptop
    $disk = Get-AstraSystemDiskInfo
    $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic Display|Remote|Virtual|Parsec|Meta' })
    $dedicated = @($gpus | Where-Object { $_.Name -match 'NVIDIA|Radeon RX|Radeon Pro|Arc' })
    $gpuName = if ($gpus.Count) { ($gpus | ForEach-Object { $_.Name }) -join ' + ' } else { 'Não identificada' }
    $uptime = (Get-Date) - $os.LastBootUpTime
    $drive = New-Object System.IO.DriveInfo($env:SystemDrive)
    $freePct = [math]::Round(100 * $drive.TotalFreeSpace / $drive.TotalSize)

    $facts = [ordered]@{
        'Sistema'      = "$winName $edition $display (build $build)"
        'Tipo'         = $(if ($laptop) { 'Notebook' } else { 'Desktop' })
        'Disco do sistema' = $(if ($disk.Model) { "$($disk.Media) $($disk.Bus) · $($disk.Model)" } else { $disk.Media })
        'Memória'      = "$ramGb GB"
        'Placa de vídeo' = $gpuName
        'Espaço livre' = "$freePct% ($(Format-AstraSize $drive.TotalFreeSpace))"
    }

    # ---------- Energia ----------
    if ($laptop) {
        $ok.Add('Notebook detectado: o plano Equilibrado é o ideal para a bateria, por isso não recomendo o Desempenho Máximo.')
        [void]$covered.Add('power-ultimate')
    } else {
        & $addTweak 'power-ultimate' 'media' 'Ativar o plano Desempenho Máximo' 'Seu PC é um desktop, então não há bateria para economizar. O plano Equilibrado reduz o clock da CPU em momentos de carga leve, o que causa pequenos atrasos ao abrir programas e jogos.'
    }

    $hibOn = Get-AstraHibernateEnabled
    $hibSize = [int64]0
    try { $hibSize = (Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction Stop).Length } catch { }
    if ($hibOn -and -not $laptop -and $hibSize -gt 1GB) {
        & $addTweak 'hibernation-off' 'media' "Desativar a hibernação e liberar $(Format-AstraSize $hibSize)" "O arquivo hiberfil.sys ocupa $(Format-AstraSize $hibSize) no disco $($env:SystemDrive). Em desktops a hibernação quase nunca é usada."
    } elseif ($hibOn -and $laptop) {
        $ok.Add('Hibernação ligada: mantida por ser notebook (útil quando a bateria acaba).')
        [void]$covered.Add('hibernation-off')
    } else { [void]$covered.Add('hibernation-off') }

    # ---------- Disco ----------
    if ($disk.Media -eq 'HDD') {
        if ($ramGb -le 8) {
            & $addTweak 'sysmain-manual' 'media' 'Colocar o SysMain em manual' "O Windows está em um HD mecânico e o PC tem $ramGb GB de RAM. O SysMain lê o disco constantemente para pré-carregar apps, o que deixa o HD em 100% de uso."
        } else { [void]$covered.Add('sysmain-manual') }
        & $addTweak 'search-indexing-manual' 'baixa' 'Colocar a indexação de pesquisa em manual' 'Em HD mecânico, o indexador do Windows Search disputa o disco com os seus programas. A pesquisa de arquivos fica mais lenta, mas o resto do sistema responde melhor.'
        $f.Add((New-AstraFinding -Id 'hdd-upgrade' -Severity 'info' -Title 'O Windows está em um HD mecânico' -Reason 'Trocar o disco do sistema por um SSD é, de longe, o maior ganho de velocidade possível: boot e abertura de programas ficam de 3 a 5 vezes mais rápidos.'))
    } elseif ($disk.Media -eq 'SSD') {
        $ok.Add("Disco do sistema é SSD ($($disk.Bus)): SysMain e indexação podem continuar ligados.")
        [void]$covered.Add('sysmain-manual'); [void]$covered.Add('search-indexing-manual')
    } else {
        [void]$covered.Add('sysmain-manual'); [void]$covered.Add('search-indexing-manual')
    }

    if ($freePct -lt 10) {
        $f.Add((New-AstraFinding -Id 'disk-full' -Severity 'alta' -Title "Disco $($env:SystemDrive) quase cheio ($freePct% livre)" -Reason 'Com menos de 10% livre, o Windows fica lento, atualizações falham e o arquivo de paginação não consegue crescer.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } elseif ($freePct -lt 20) {
        $f.Add((New-AstraFinding -Id 'disk-low' -Severity 'media' -Title "Pouco espaço em $($env:SystemDrive) ($freePct% livre)" -Reason 'O ideal é manter pelo menos 20% livre no disco do sistema.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } else { $ok.Add("Espaço livre no $($env:SystemDrive): $freePct%.") }
    if ($freePct -lt 20) {
        & $addTweak 'reserved-storage-off' 'media' 'Liberar o armazenamento reservado do Windows' 'Com pouco espaço livre, vale recuperar os cerca de 7 GB que o Windows guarda para atualizações. Ele continua conseguindo se atualizar usando o espaço livre normal.'
    } else { [void]$covered.Add('reserved-storage-off') }

    Write-AstraLog 'Diagnóstico: medindo arquivos temporários...'
    $junk = [int64]0
    foreach ($c in (Get-AstraCleanupTargets | Where-Object { $_.Id -in 'user-temp', 'win-temp', 'wu-cache', 'do-cache', 'crash' })) {
        try { $junk += [int64](Measure-AstraCleanupTarget -Target $c) } catch { }
    }
    if ($junk -gt 2GB) {
        $f.Add((New-AstraFinding -Id 'junk' -Severity 'media' -Title "$(Format-AstraSize $junk) em arquivos temporários" -Reason 'Temporários, cache do Windows Update e despejos de memória que podem ser apagados com segurança.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } elseif ($junk -gt 500MB) {
        $f.Add((New-AstraFinding -Id 'junk' -Severity 'baixa' -Title "$(Format-AstraSize $junk) em arquivos temporários" -Reason 'Não é urgente, mas dá para recuperar esse espaço na aba Limpeza.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } else { $ok.Add("Pouco lixo acumulado ($(Format-AstraSize $junk)).") }

    # ---------- GPU e jogos ----------
    $hagsGpu = @($gpus | Where-Object { Get-AstraGpuSupportsHags $_.Name }) | Select-Object -First 1
    if ($hagsGpu -and $build -ge 19041) {
        & $addTweak 'hags' 'baixa' 'Ativar o agendamento de GPU por hardware' "Sua $($hagsGpu.Name) suporta HAGS. Ele transfere parte do agendamento de quadros para a própria GPU e pode reduzir a latência em jogos."
    } else { [void]$covered.Add('hags') }

    if ($dedicated.Count -gt 0) {
        & $addTweak 'game-dvr' 'media' 'Desativar a gravação em segundo plano (Game DVR)' 'Você tem uma placa de vídeo dedicada, então provavelmente joga. A gravação contínua da Xbox Game Bar consome GPU e custa FPS.'
        & $addTweak 'game-priority' 'baixa' 'Dar prioridade de CPU e GPU aos jogos' 'Ajusta o agendador multimídia do Windows para reservar mais tempo de processamento aos jogos.'
        & $addTweak 'network-throttling' 'baixa' 'Remover a limitação de rede multimídia' 'Pode reduzir o ping em jogos online quando há áudio ou vídeo tocando ao mesmo tempo.'
        if (@($dedicated | Where-Object { $_.Name -match 'NVIDIA|Radeon' }).Count -gt 0) {
            & $addTweak 'wu-no-drivers' 'baixa' 'Impedir o Windows Update de trocar o driver de vídeo' 'Você instala o driver pelo site da NVIDIA ou AMD. Às vezes o Windows Update substitui esse driver por uma versão mais antiga e genérica, o que causa queda de FPS ou falhas.'
        } else { [void]$covered.Add('wu-no-drivers') }
        $vbsRunning = $false
        try {
            $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
            $vbsRunning = @($dg.SecurityServicesRunning) -contains 2
        } catch { }
        if ($vbsRunning) {
            & $addTweak 'vbs-off' 'baixa' 'Desligar a Integridade da Memória (VBS/HVCI)' 'Ela está ligada e pode custar de 5% a 10% de FPS em alguns jogos. É uma proteção extra contra ataques avançados, então só desligue se o foco do PC for jogos e você souber dessa troca.'
        } else { [void]$covered.Add('vbs-off') }
        foreach ($g in $dedicated) {
            try {
                $age = ((Get-Date) - [datetime]$g.DriverDate).Days
                if ($age -gt 180) {
                    $url = if ($g.Name -match 'NVIDIA') { 'https://www.nvidia.com/pt-br/drivers/' } elseif ($g.Name -match 'AMD|Radeon') { 'https://www.amd.com/pt/support/download/drivers.html' } else { 'https://www.intel.com.br/content/www/br/pt/download-center/home.html' }
                    $f.Add((New-AstraFinding -Id 'gpu-driver' -Severity 'media' -Title "Driver da placa de vídeo com $([int]($age / 30)) meses" -Reason "O driver da $($g.Name) é de $(([datetime]$g.DriverDate).ToString('MM/yyyy')). Drivers novos trazem correções e ganhos de desempenho em jogos." -Action run -Target $url -ActionLabel 'Baixar driver'))
                } else { $ok.Add("Driver da $($g.Name) está atualizado ($(([datetime]$g.DriverDate).ToString('MM/yyyy'))).") }
            } catch { }
        }
    } else {
        [void]$covered.Add('game-priority'); [void]$covered.Add('network-throttling'); [void]$covered.Add('hags'); [void]$covered.Add('wu-no-drivers'); [void]$covered.Add('vbs-off')
        & $addTweak 'transparency-off' 'baixa' 'Desativar efeitos de transparência' 'Seu PC usa vídeo integrado. Desligar a transparência alivia a GPU e a memória compartilhada.'
    }

    # ---------- Memória ----------
    if ($ramGb -lt 8) {
        $f.Add((New-AstraFinding -Id 'low-ram' -Severity 'info' -Title "Pouca memória RAM ($ramGb GB)" -Reason 'Com menos de 8 GB, o Windows usa muito o arquivo de paginação. Fechar apps em segundo plano ajuda, e um upgrade de RAM traria o maior ganho.'))
        & $addTweak 'background-apps' 'media' 'Bloquear apps da Store em segundo plano' "Com $ramGb GB de RAM, cada processo em segundo plano faz diferença."
        & $addTweak 'widgets-off' 'media' 'Desativar Widgets' "O painel de Widgets mantém processos do WebView abertos e ocupa RAM que faz falta com $ramGb GB."
    }

    # ---------- Windows 11 ----------
    if ($isWin11) {
        & $addTweak 'classic-context-menu' 'baixa' 'Usar o menu de contexto clássico' 'No Windows 11 o botão direito esconde metade das opções em "Mostrar mais opções". O menu clássico mostra tudo de uma vez.'
        & $addTweak 'copilot-off' 'baixa' 'Desativar o Copilot' 'O Copilot fica carregado em segundo plano. Se você não usa, dá para desligar.'
    } else { [void]$covered.Add('classic-context-menu'); [void]$covered.Add('copilot-off') }
    if ($build -lt 26100) { [void]$covered.Add('recall-off') }

    # ---------- Inicialização ----------
    Write-AstraLog 'Diagnóstico: verificando programas de inicialização...'
    $startup = @(Get-AstraStartupItems)
    if ($startup.Count -ge 8) {
        $list = ($startup | Select-Object -First 6) -join ', '
        $more = if ($startup.Count -gt 6) { " e mais $($startup.Count - 6)" } else { '' }
        $f.Add((New-AstraFinding -Id 'startup' -Severity 'media' -Title "$($startup.Count) programas abrem junto com o Windows" -Reason "Cada um atrasa o login e fica usando memória: $list$more. Desative os que você não precisa logo ao ligar o PC." -Action page -Target 'Startup' -ActionLabel 'Gerenciar'))
    } else { $ok.Add("Poucos programas na inicialização ($($startup.Count)).") }

    # ---------- Saúde ----------
    Write-AstraLog 'Diagnóstico: verificando saúde do sistema...'
    if ($uptime.TotalDays -ge 7) {
        $f.Add((New-AstraFinding -Id 'uptime' -Severity 'baixa' -Title "PC ligado há $([int]$uptime.TotalDays) dias sem reiniciar" -Reason 'Reiniciar de vez em quando libera memória, aplica atualizações e encerra processos travados. Com a Inicialização Rápida, "desligar" não conta como reinício.'))
    }
    $pending = (Test-AstraRegKey 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or (Test-AstraRegKey 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
    if ($pending) {
        $f.Add((New-AstraFinding -Id 'reboot-pending' -Severity 'media' -Title 'Há uma reinicialização pendente' -Reason 'Atualizações já instaladas só terminam de ser aplicadas depois de reiniciar.'))
    }
    try {
        $last = Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
        if ($last) {
            $days = ((Get-Date) - [datetime]$last.InstalledOn).Days
            if ($days -gt 60) {
                $f.Add((New-AstraFinding -Id 'updates' -Severity 'media' -Title "Última atualização do Windows há $days dias" -Reason 'Atualizações de segurança saem todo mês. Ficar muito tempo sem atualizar deixa o PC exposto.' -Action run -Target 'ms-settings:windowsupdate' -ActionLabel 'Abrir Windows Update'))
            } else { $ok.Add("Windows atualizado (última atualização há $days dias).") }
        }
    } catch { }
    try {
        $since = (Get-Date).AddDays(-30)
        $ack = Get-AstraShutdownAck
        $kpAll = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since } -ErrorAction SilentlyContinue)
        $kp = @($kpAll | Where-Object { -not $ack -or $_.TimeCreated -gt $ack }).Count
        $bsod = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $since } -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting' }).Count
        if ($bsod -gt 0) {
            $f.Add((New-AstraFinding -Id 'bsod' -Severity 'alta' -Title "$bsod tela(s) azul(is) nos últimos 30 dias" -Reason 'Telas azuis geralmente vêm de driver com defeito, RAM instável ou overclock. Verifique o que mudou recentemente e atualize os drivers.' -Action analyze -Target 'shutdowns' -ActionLabel 'Analisar'))
        } elseif ($kp -gt 0) {
            $f.Add((New-AstraFinding -Id 'unexpected-shutdown' -Severity 'media' -Title "$kp desligamento(s) inesperado(s) nos últimos 30 dias" -Reason 'O PC desligou sem passar pelo processo normal. Clique em Analisar e o Astra lê os registros do Windows para dizer o que aconteceu em cada vez.' -Action analyze -Target 'shutdowns' -ActionLabel 'Analisar'))
        } elseif ($kpAll.Count -gt 0) { $ok.Add("Nenhum desligamento inesperado novo desde $($ack.ToString('dd/MM HH:mm')) (os $($kpAll.Count) anteriores você marcou como já vistos).") }
        else { $ok.Add('Nenhum travamento ou tela azul nos últimos 30 dias.') }
    } catch { }
    $av = Get-AstraAntivirusState
    $defChosen = @((Get-AstraState).applied | Where-Object { $_.id -eq 'defender-off' }).Count -gt 0
    if ($defChosen -and $av.State -eq 'off') { $av.State = 'chosen' }
    switch ($av.State) {
        'ok'   { $ok.Add("Antivírus ativo: $($av.Names).") }
        'chosen' { $ok.Add('Defender desligado por sua escolha na aba Cuidado.') }
        'off'  { $f.Add((New-AstraFinding -Id 'antivirus' -Severity 'alta' -Title 'Proteção antivírus desligada' -Reason "Antivírus encontrado ($($av.Names)), mas a proteção em tempo real está desativada." -Action run -Target 'windowsdefender:' -ActionLabel 'Abrir Segurança')) }
        'none' { $f.Add((New-AstraFinding -Id 'antivirus' -Severity 'alta' -Title 'Nenhum antivírus encontrado' -Reason 'Nenhum antivírus está registrado no Windows.' -Action run -Target 'windowsdefender:' -ActionLabel 'Abrir Segurança')) }
    }

    # ---------- Instaladores danificados (ex.: Visual C++) ----------
    Write-AstraLog 'Diagnóstico: verificando o cache de instaladores do Windows...'
    try {
        $broken = @(Get-AstraBrokenInstallerCache)
        $vc = @($broken | Where-Object { $_.Name -match 'Visual C\+\+' })
        if ($vc.Count -gt 0) {
            $vcNames = ($vc | ForEach-Object { $_.Name } | Select-Object -Unique) -join ', '
            $f.Add((New-AstraFinding -Id 'vc-broken-cache' -Severity 'media' -Title 'Visual C++ com o instalador danificado' -Reason "O Windows perdeu a cópia do instalador (em C:\Windows\Installer) destes itens: $vcNames. Sem ela, atualizar ou remover falha (erros 1612/1714) e alguns jogos e programas que dependem dessa versão não abrem. Para corrigir: 1) abra o solucionador da Microsoft ""Program Install and Uninstall"" e desinstale essas entradas; 2) reinstale pelo site da Microsoft: aka.ms/vs/17/release/vc_redist.x64.exe e aka.ms/vs/17/release/vc_redist.x86.exe; 3) reinicie o PC."))
        } elseif ($broken.Count -gt 0) {
            $bNames = ($broken | ForEach-Object { $_.Name } | Select-Object -Unique | Select-Object -First 4) -join ', '
            $f.Add((New-AstraFinding -Id 'broken-cache' -Severity 'baixa' -Title "$($broken.Count) programa(s) com o instalador danificado" -Reason "O Windows perdeu a cópia do instalador de: $bNames. Isso pode fazer atualizar ou remover esses programas falhar. Se algum der erro, use o solucionador ""Program Install and Uninstall"" da Microsoft para removê-lo e instale de novo."))
        } else { $ok.Add('Cache de instaladores do Windows íntegro.') }
    } catch { }

    # ---------- Configurações que prejudicam o PC ----------
    Write-AstraLog 'Diagnóstico: procurando configurações prejudiciais...'
    $fixes = @($Tweaks | Where-Object { $_.fix })
    $harmCount = 0
    # Opções da aba Cuidado que o próprio usuário ligou pelo Astra não contam como problema
    $chosenIds = @((Get-AstraState).applied | ForEach-Object { $_.id })
    $silenced = @{}
    foreach ($t in @($Tweaks | Where-Object { $_.silences -and ($chosenIds -contains $_.id) })) {
        foreach ($x in @($t.silences)) { $silenced[$x] = $t.name }
    }
    foreach ($t in $fixes) {
        [void]$covered.Add($t.id)
        if ($silenced.ContainsKey($t.id)) { $ok.Add("Escolha sua na aba Cuidado: $($silenced[$t.id])."); continue }
        $problem = $false
        try { $problem = Test-AstraFixProblem -Tweak $t } catch { }
        if ($problem) {
            $harmCount++
            $f.Add((New-AstraFinding -Id $t.id -Severity $t.fix.severity -Title $t.fix.title -Reason $t.fix.reason -Action tweak -Target $t.id -ActionLabel 'Corrigir' -Harmful))
        }
    }
    # Otimizações (do Astra ou de outros programas) que não combinam com este PC
    $activePlan = Get-AstraActivePowerPlan
    if ($laptop -and $activePlan -in @((Get-AstraPlanGuid), (Get-AstraUltimateGuid), (Get-AstraHighPerfGuid))) {
        $harmCount++
        if ($st['power-ultimate']) {
            $f.Add((New-AstraFinding -Id 'laptop-power' -Severity 'media' -Harmful -Title 'Plano de alto desempenho em um notebook' -Reason 'Em notebook, esse plano mantém a CPU sempre acelerada: esquenta mais, a ventoinha trabalha mais e a bateria dura bem menos. Desfazer volta ao plano anterior.' -Action undo -Target 'power-ultimate' -ActionLabel 'Desfazer'))
        } else {
            $f.Add((New-AstraFinding -Id 'laptop-power' -Severity 'media' -Harmful -Title 'Plano de alto desempenho em um notebook' -Reason 'Em notebook, esse plano mantém a CPU sempre acelerada: esquenta mais e a bateria dura bem menos. Use Equilibrado e deixe o Windows acelerar quando precisar.' -Action run -Target 'powercfg.cpl' -ActionLabel 'Opções de energia'))
        }
    }
    if ($laptop -and $st['hibernation-off']) {
        $harmCount++
        $f.Add((New-AstraFinding -Id 'laptop-hibernate' -Severity 'baixa' -Harmful -Title 'Hibernação desativada em um notebook' -Reason 'Sem hibernação, se a bateria acabar com o notebook em suspensão, o trabalho aberto é perdido.' -Action undo -Target 'hibernation-off' -ActionLabel 'Desfazer'))
    }
    if ($disk.Media -eq 'SSD' -and $ramGb -ge 8 -and $st['sysmain-manual']) {
        $harmCount++
        $f.Add((New-AstraFinding -Id 'ssd-sysmain' -Severity 'baixa' -Harmful -Title 'SysMain desligado sem necessidade' -Reason "Seu disco é SSD e você tem $ramGb GB de RAM. Nesse caso o SysMain ajuda os programas a abrirem mais rápido, sem pesar no disco." -Action undo -Target 'sysmain-manual' -ActionLabel 'Desfazer'))
    }
    try {
        $hosts = Get-Content -LiteralPath "$env:windir\System32\drivers\etc\hosts" -ErrorAction Stop | Where-Object { $_ -notmatch '^\s*#' -and $_ -match '(windowsupdate|update\.microsoft|delivery\.mp\.microsoft|wustat)' }
        if (@($hosts).Count -gt 0) {
            $harmCount++
            $f.Add((New-AstraFinding -Id 'hosts-wu' -Severity 'media' -Harmful -Title 'Arquivo hosts bloqueando o Windows Update' -Reason "Há $(@($hosts).Count) linha(s) no arquivo hosts apontando servidores de atualização da Microsoft para lugar nenhum. Isso impede atualizações de segurança. Apague essas linhas no Bloco de Notas (abra como administrador)." -Action run -Target "$env:windir\System32\drivers\etc" -ActionLabel 'Abrir pasta'))
        }
    } catch { }
    if ($harmCount -eq 0) { $ok.Add("Nenhuma configuração prejudicial encontrada ($($fixes.Count + 4) verificações).") }

    # Novidades que dependem da máquina
    if (-not $isWin11) { [void]$covered.Add('windowed-optimizations'); [void]$covered.Add('end-task-taskbar') }
    if ($laptop) { [void]$covered.Add('power-throttling-off') }
    elseif ($dedicated.Count -gt 0) {
        & $addTweak 'power-throttling-off' 'baixa' 'Desativar a limitação de energia dos processos' 'Em desktop não há bateria para poupar. Sem o Power Throttling, programas em segundo plano (como Discord e OBS durante o jogo) não têm a CPU reduzida.'
    }
    if ($isWin11 -and $dedicated.Count -gt 0) {
        & $addTweak 'windowed-optimizations' 'baixa' 'Ativar otimizações para jogos em janela' 'No Windows 11, jogos em janela ou sem bordas passam a ter latência parecida com a tela cheia.'
    }

    # ---------- Demais otimizações recomendadas ainda desligadas ----------
    foreach ($t in $Tweaks) {
        if ($covered.Contains($t.id) -or $st[$t.id]) { continue }
        if (@($t.presets) -notcontains 'recomendado') { continue }
        $sev = if ($t.impact -in 'Alto', 'Médio') { 'media' } else { 'baixa' }
        $f.Add((New-AstraFinding -Id $t.id -Severity $sev -Title $t.name -Reason $t.description -Action tweak -Target $t.id -ActionLabel 'Aplicar'))
    }
    $activeCount = @($Tweaks | Where-Object { -not $_.fix -and $st[$_.id] }).Count
    if ($activeCount -gt 0) { $ok.Add("$activeCount otimizações do Astra já estão ativas.") }

    # ---------- Pontuação de saúde ----------
    $penalty = 0
    foreach ($x in $f) { switch ($x.Severity) { 'alta' { $penalty += 10 } 'media' { $penalty += 4 } 'baixa' { $penalty += 1 } } }
    $score = [math]::Max(5, 100 - $penalty)
    $order = @{ alta = 0; media = 1; baixa = 2; info = 3 }
    $sorted = @($f | Sort-Object { if ($_.Harmful) { -1 } else { $order[$_.Severity] } }, { $order[$_.Severity] })

    Write-AstraLog "Diagnóstico concluído: $($sorted.Count) ponto(s) para revisar." 'OK'
    return @{ Facts = $facts; Findings = $sorted; Ok = @($ok); Score = $score; Status = $st; Time = (Get-Date).ToString('HH:mm') }
}
# ===== src\core\Startup.ps1 =====
# Astra Cleaner Optimizations - programas de inicialização
# Usa o mesmo mecanismo do Gerenciador de Tarefas (chaves StartupApproved): nada é apagado,
# o programa só deixa de abrir sozinho, e religar volta exatamente como estava.

function Get-AstraStartupSources {
    $ap = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    return @(
        @{ Kind = 'reg'; Scope = 'Usuário atual'; Source = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKCU\$ap\Run" }
        @{ Kind = 'reg'; Scope = 'Todos os usuários'; Source = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKLM\$ap\Run" }
        @{ Kind = 'reg'; Scope = 'Todos os usuários'; Source = 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKLM\$ap\Run32" }
        @{ Kind = 'folder'; Scope = 'Usuário atual'; Source = [Environment]::GetFolderPath('Startup'); Approved = "HKCU\$ap\StartupFolder" }
        @{ Kind = 'folder'; Scope = 'Todos os usuários'; Source = [Environment]::GetFolderPath('CommonStartup'); Approved = "HKLM\$ap\StartupFolder" }
    )
}

function Test-AstraStartupEnabled {
    param([string]$Approved, [string]$ValueName)
    $v = Get-AstraRegValue -Path $Approved -Name $ValueName
    if (-not $v.Exists -or $v.Type -ne 'Binary' -or -not $v.Value) { return $true }
    $b = [Convert]::FromBase64String($v.Value)
    return (($b[0] -band 1) -eq 0)
}

function Get-AstraExeCompany {
    param([string]$Command)
    try {
        $cmd = [Environment]::ExpandEnvironmentVariables($Command.Trim())
        $path = $null
        if ($cmd.StartsWith('"')) { $path = $cmd.Substring(1, $cmd.IndexOf('"', 1) - 1) }
        elseif ($cmd -match '^(.+?\.(exe|lnk|bat|cmd))') { $path = $Matches[1] }
        if ($path -and (Test-Path -LiteralPath $path)) {
            $vi = (Get-Item -LiteralPath $path).VersionInfo
            if ($vi.CompanyName) { return $vi.CompanyName.Trim() }
        }
    } catch { }
    return ''
}

function Get-AstraStartupEntries {
    $list = @()
    foreach ($src in (Get-AstraStartupSources)) {
        if ($src.Kind -eq 'reg') {
            $r = Get-AstraRegBase $src.Source
            try {
                $key = $r.Base.OpenSubKey($r.SubKey, $false)
                if (-not $key) { continue }
                try {
                    foreach ($n in $key.GetValueNames()) {
                        if (-not $n) { continue }
                        $cmd = [string]$key.GetValue($n)
                        $list += @{ Name = $n; Command = $cmd; Scope = $src.Scope; Approved = $src.Approved; ValueName = $n
                                    Enabled = (Test-AstraStartupEnabled $src.Approved $n); Company = (Get-AstraExeCompany $cmd) }
                    }
                } finally { $key.Close() }
            } finally { $r.Base.Close() }
        } elseif ($src.Source -and (Test-Path -LiteralPath $src.Source)) {
            foreach ($f in (Get-ChildItem -LiteralPath $src.Source -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
                $list += @{ Name = [IO.Path]::GetFileNameWithoutExtension($f.Name); Command = $f.FullName; Scope = $src.Scope; Approved = $src.Approved; ValueName = $f.Name
                            Enabled = (Test-AstraStartupEnabled $src.Approved $f.Name); Company = '' }
            }
        }
    }
    return @($list | Sort-Object { -not $_.Enabled }, { $_.Name })
}

function Set-AstraStartupEnabled {
    param([string]$Approved, [string]$ValueName, [bool]$Enabled)
    $bytes = New-Object byte[] 12
    if ($Enabled) { $bytes[0] = 2 }
    else {
        $bytes[0] = 3
        [BitConverter]::GetBytes((Get-Date).ToFileTime()).CopyTo($bytes, 4)
    }
    Set-AstraRegValue -Path $Approved -Name $ValueName -Type Binary -Value $bytes
}
# ===== src\core\Tools.ps1 =====
# Astra Cleaner Optimizations - ferramentas de reparo

function Invoke-AstraProcess {
    param([string]$File, [string[]]$Arguments)
    $p = Start-Process -FilePath $File -ArgumentList $Arguments -WindowStyle Hidden -Wait -PassThru
    return $p.ExitCode
}

function Invoke-AstraTool {
    param([Parameter(Mandatory)][string]$Id)
    switch ($Id) {
        'repair' {
            Write-AstraLog 'DISM: verificando e reparando a imagem do Windows (10 a 20 minutos)...'
            $c = Invoke-AstraProcess "$env:windir\System32\dism.exe" @('/Online', '/Cleanup-Image', '/RestoreHealth')
            if ($c -eq 0) { Write-AstraLog 'DISM concluído sem erros.' 'OK' } else { Write-AstraLog "DISM terminou com código $c." 'AVISO' }
            Write-AstraLog 'SFC: verificando arquivos do sistema (5 a 15 minutos)...'
            $c = Invoke-AstraProcess "$env:windir\System32\sfc.exe" @('/scannow')
            if ($c -eq 0) { Write-AstraLog 'SFC concluído. Detalhes em C:\Windows\Logs\CBS\CBS.log.' 'OK' } else { Write-AstraLog "SFC terminou com código $c. Detalhes em C:\Windows\Logs\CBS\CBS.log." 'AVISO' }
            return 'Reparo concluído. Reinicie o computador para terminar de aplicar as correções.'
        }
        'network' {
            Write-AstraLog 'Resetando Winsock, TCP/IP e cache de DNS...'
            [void](Invoke-AstraProcess "$env:windir\System32\netsh.exe" @('winsock', 'reset'))
            [void](Invoke-AstraProcess "$env:windir\System32\netsh.exe" @('int', 'ip', 'reset'))
            [void](Invoke-AstraProcess "$env:windir\System32\ipconfig.exe" @('/flushdns'))
            Write-AstraLog 'Rede resetada.' 'OK'
            return 'Rede resetada. Reinicie o computador para concluir.'
        }
        'dns' {
            [void](Invoke-AstraProcess "$env:windir\System32\ipconfig.exe" @('/flushdns'))
            Write-AstraLog 'Cache de DNS limpo.' 'OK'
            return 'Cache de DNS limpo.'
        }
        'explorer' {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
            Write-AstraLog 'Explorer reiniciado.' 'OK'
            return 'Explorer reiniciado (barra de tarefas e área de trabalho recarregadas).'
        }
        'restorepoint' {
            Write-AstraLog 'Criando ponto de restauração...'
            if (New-AstraRestorePoint -Description 'Astra Cleaner - ponto manual') { return 'Ponto de restauração criado.' }
            return 'Não foi possível criar o ponto de restauração. Veja a Atividade para detalhes.'
        }
        'winupdate' {
            return (Enable-AstraWindowsUpdate)
        }
    }
}

# Reativa o Windows Update por completo, de uma vez: serviços, políticas, pausas e tarefas.
# Pensado para desfazer "desligadores" (Windows Update Blocker, scripts de debloat) que travam
# o WU por vários lados ao mesmo tempo. Usa Set-AstraBedrockService, que destrava até serviços
# bloqueados por ACL (take ownership + remover regras "negar" como SYSTEM).
function Enable-AstraWindowsUpdate {
    $changes = New-Object System.Collections.Generic.List[string]
    $fails = New-Object System.Collections.Generic.List[string]
    Write-AstraLog 'Windows Update: reativando tudo (serviços, políticas, pausas e tarefas)...'

    # 1) Serviços na configuração de fábrica
    $svcs = @(
        @{ Name = 'wuauserv'; Want = 'Manual'; Title = 'Windows Update' }
        @{ Name = 'UsoSvc'; Want = 'AutomaticDelayed'; Title = 'Orquestrador de Atualizações' }
        @{ Name = 'WaaSMedicSvc'; Want = 'Manual'; Title = 'Reparo do Windows Update (Medic)' }
        @{ Name = 'BITS'; Want = 'Manual'; Title = 'Transferência em segundo plano (BITS)' }
        @{ Name = 'DoSvc'; Want = 'Manual'; Title = 'Otimização de Entrega' }
        @{ Name = 'cryptsvc'; Want = 'Automatic'; Title = 'Serviços de Criptografia' }
        @{ Name = 'TrustedInstaller'; Want = 'Manual'; Title = 'Instalador de Módulos do Windows' }
    )
    foreach ($s in $svcs) {
        if (-not (Get-AstraServiceStartup -Name $s.Name)) { continue }  # não existe nesta máquina
        try { Set-AstraBedrockService -Name $s.Name -Want $s.Want; $changes.Add("$($s.Title) ligado") }
        catch { Write-AstraLog "  $($s.Title): $($_.Exception.Message)" 'AVISO'; $fails.Add($s.Title) }
    }

    # 2) Políticas que bloqueiam ou escondem o Windows Update
    $pol = @(
        @{ Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Names = @('NoAutoUpdate', 'AUOptions', 'UseWUServer', 'NoAutoRebootWithLoggedOnUsers') }
        @{ Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Names = @('DisableWindowsUpdateAccess', 'DoNotConnectToWindowsUpdateInternetLocations', 'SetDisableUXWUAccess', 'DisableDualScan', 'WUServer', 'WUStatusServer', 'TargetReleaseVersion', 'TargetReleaseVersionInfo', 'ProductVersion') }
        @{ Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update'; Names = @('NoAutoUpdate', 'AUOptions') }
        @{ Path = 'HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ActivateUpdate'; Names = @('value') }
    )
    $polN = 0
    foreach ($p in $pol) {
        foreach ($n in $p.Names) {
            $v = Get-AstraRegValue -Path $p.Path -Name $n
            if ($v.Exists) { try { Remove-AstraRegValue -Path $p.Path -Name $n; $polN++; Write-AstraLog "  política removida: $n" } catch { } }
        }
    }
    if ($polN) { $changes.Add("$polN política(s) de bloqueio removida(s)") }

    # 3) Pausas de atualização ("adiar por N dias")
    $ux = 'HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    $pauseN = 0
    foreach ($n in 'PauseUpdatesExpiryTime', 'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime', 'PauseUpdatesStartTime', 'FlightSettingsMaxPauseDays') {
        $v = Get-AstraRegValue -Path $ux -Name $n
        if ($v.Exists) { try { Remove-AstraRegValue -Path $ux -Name $n; $pauseN++ } catch { } }
    }
    if ($pauseN) { $changes.Add('pausa de atualizações removida') }

    # 4) Tarefas agendadas do Windows Update que tenham sido desativadas
    $taskN = 0
    foreach ($base in '\Microsoft\Windows\WindowsUpdate\', '\Microsoft\Windows\UpdateOrchestrator\', '\Microsoft\Windows\InstallService\', '\Microsoft\Windows\WaaSMedic\') {
        foreach ($t in @(Get-ScheduledTask -TaskPath $base -ErrorAction SilentlyContinue | Where-Object { $_.State -eq 'Disabled' })) {
            try { Enable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null; $taskN++ } catch { }
        }
    }
    if ($taskN) { $changes.Add("$taskN tarefa(s) reativada(s)") }

    # 5) Liga os serviços agora
    foreach ($n in 'wuauserv', 'BITS', 'UsoSvc') { try { Start-Service -Name $n -ErrorAction Stop } catch { } }

    if ($fails.Count) {
        Write-AstraLog "Windows Update: reativado, mas $($fails.Count) serviço(s) resistiram." 'AVISO'
        return "Liguei o Windows Update: $($changes -join '; '). Mas estes resistiram: $($fails -join ', '). Quase sempre é um bloqueador ativo (ex.: Windows Update Blocker): abra ele, clique em Ativar/Enable e rode de novo. Reinicie o PC no final."
    }
    Write-AstraLog 'Windows Update: tudo reativado.' 'OK'
    if (-not $changes.Count) { return 'O Windows Update já estava ligado e sem bloqueios. Nada a mudar.' }
    return "Pronto: $($changes -join '; '). Reinicie o PC e depois abra Configurações > Windows Update > Procurar atualizações."
}
# ===== src\core\Events.ps1 =====
# Análise de desligamentos inesperados e telas azuis a partir dos registros do Windows.
# Lê apenas: Kernel-Power 41, EventLog 6008, BugCheck 1001, WHEA-Logger e erros do Sistema
# nos minutos antes de cada queda. Nada é alterado.

function Get-AstraBugcheckInfo {
    param([int64]$Code)
    $map = @{
        0x0A  = @('IRQL_NOT_LESS_OR_EQUAL', 'Um driver acessou memória de forma errada. Normalmente driver com defeito, às vezes RAM instável.')
        0x1A  = @('MEMORY_MANAGEMENT', 'Erro no gerenciamento de memória. Forte suspeita de RAM com defeito ou perfil XMP/EXPO instável.')
        0x1E  = @('KMODE_EXCEPTION_NOT_HANDLED', 'Um driver causou uma exceção. Atualize ou reinstale drivers recentes.')
        0x3B  = @('SYSTEM_SERVICE_EXCEPTION', 'Falha dentro de um driver ou serviço do sistema. Muito comum com driver de vídeo ou antivírus.')
        0x50  = @('PAGE_FAULT_IN_NONPAGED_AREA', 'Acesso a memória inválida. Pode ser driver, RAM ou disco com problema.')
        0x7E  = @('SYSTEM_THREAD_EXCEPTION_NOT_HANDLED', 'Um driver travou o sistema. Atualize drivers de vídeo, rede e chipset.')
        0x7F  = @('UNEXPECTED_KERNEL_MODE_TRAP', 'Erro de hardware ou overclock instável.')
        0x9F  = @('DRIVER_POWER_STATE_FAILURE', 'Um driver não respondeu ao entrar ou sair da suspensão. Atualize drivers (rede, USB, vídeo).')
        0xC2  = @('BAD_POOL_CALLER', 'Driver com defeito usando memória de forma errada.')
        0xD1  = @('DRIVER_IRQL_NOT_LESS_OR_EQUAL', 'Driver com defeito, muito comum em placas de rede e Wi-Fi.')
        0xEF  = @('CRITICAL_PROCESS_DIED', 'Um processo essencial do Windows foi encerrado. Rode a ferramenta Reparar arquivos do Windows.')
        0x101 = @('CLOCK_WATCHDOG_TIMEOUT', 'Um núcleo da CPU parou de responder. Muito ligado a overclock, undervolt ou BIOS desatualizada.')
        0x116 = @('VIDEO_TDR_FAILURE', 'A placa de vídeo parou de responder. Driver de vídeo, overclock da GPU ou temperatura.')
        0x117 = @('VIDEO_TDR_TIMEOUT_DETECTED', 'A placa de vídeo parou de responder. Driver de vídeo, overclock da GPU ou temperatura.')
        0x124 = @('WHEA_UNCORRECTABLE_ERROR', 'Erro de hardware informado pela própria CPU: overclock, voltagem, temperatura ou peça com defeito.')
        0x133 = @('DPC_WATCHDOG_VIOLATION', 'Um driver demorou demais para responder. Comum com driver de SSD/SATA ou firmware antigo.')
        0x139 = @('KERNEL_SECURITY_CHECK_FAILURE', 'Corrupção detectada no núcleo do Windows, normalmente por driver ou RAM.')
        0x154 = @('UNEXPECTED_STORE_EXCEPTION', 'Erro ao ler a memória compactada ou o disco. Verifique a saúde do SSD.')
        0x19  = @('BAD_POOL_HEADER', 'Memória corrompida por driver ou RAM.')
        0x3D  = @('INTERRUPT_EXCEPTION_NOT_HANDLED', 'Driver ou hardware com defeito.')
    }
    if ($map.ContainsKey([int]$Code)) { return @{ Name = $map[[int]$Code][0]; Hint = $map[[int]$Code][1] } }
    return @{ Name = ('0x{0:X}' -f $Code); Hint = 'Código menos comum. Pesquise o nome do código junto com o modelo do seu PC.' }
}

function Get-AstraEventData {
    param($Event)
    $h = @{}
    try {
        $x = [xml]$Event.ToXml()
        foreach ($d in $x.Event.EventData.Data) { if ($d.Name) { $h[$d.Name] = $d.'#text' } }
    } catch { }
    return $h
}

function Get-AstraShutdownAnalysis {
    param([int]$Days = 30)
    Write-AstraLog 'Análise: lendo registros de desligamento do Windows...'
    $since = (Get-Date).AddDays(-$Days)
    $kp = @(); try { $kp = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since } -ErrorAction Stop) } catch { }
    $bc = @(); try { $bc = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $since } -ErrorAction Stop | Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting' }) } catch { }
    $whea = @(); try { $whea = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $since } -ErrorAction Stop) } catch { }
    $e6008 = @(); try { $e6008 = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'EventLog'; Id = 6008; StartTime = $since } -ErrorAction Stop) } catch { }

    $items = New-Object System.Collections.Generic.List[object]
    $counts = @{ bsod = 0; button = 0; power = 0; sleep = 0; hardware = 0 }
    foreach ($e in ($kp | Sort-Object TimeCreated -Descending | Select-Object -First 12)) {
        $d = Get-AstraEventData $e
        $code = [int64]0; [void][int64]::TryParse([string]$d['BugcheckCode'], [ref]$code)
        $button = [string]$d['PowerButtonTimestamp']
        $sleep = [string]$d['SleepInProgress']
        [datetime]$t = $e.TimeCreated
        # O evento 41 é gravado na volta; o 6008 diz a hora real da queda
        $crashAt = $null
        $near = $null
        foreach ($x in $e6008) { if ([math]::Abs(([datetime]$x.TimeCreated - $t).TotalMinutes) -lt 10) { $near = $x; break } }
        if ($near) {
            $p = @($near.Properties | ForEach-Object { [string]$_.Value })
            if ($p.Count -ge 2) { try { $crashAt = [datetime]::Parse(("{0} {1}" -f $p[1], $p[0]) -replace '[‎‏]', '') } catch { } }
        }
        $w = @($whea | Where-Object { [datetime]$_.TimeCreated -le $t -and [datetime]$_.TimeCreated -ge $t.AddHours(-24) })

        if ($code -ne 0) {
            $info = Get-AstraBugcheckInfo $code
            $cause = "Tela azul: $($info.Name)"
            $detail = $info.Hint
            $counts.bsod++
        } elseif ($button -and $button -ne '0') {
            $cause = 'Botão de ligar segurado'
            $detail = 'Alguém segurou o botão de ligar para forçar o desligamento. Se foi porque o PC congelou, o travamento é o problema real.'
            $counts.button++
        } elseif ($sleep -and $sleep -ne '0' -and $sleep -ne 'false') {
            $cause = 'Falha ao voltar da suspensão'
            $detail = 'O PC estava em suspensão e não acordou direito. Normalmente é driver (vídeo, rede, USB) ou BIOS desatualizada.'
            $counts.sleep++
        } elseif ($w.Count -gt 0) {
            $cause = 'Erro de hardware antes de desligar'
            $detail = "O Windows registrou $($w.Count) erro(s) de hardware (WHEA) nas 24 h anteriores. Suspeite de overclock, RAM (XMP/EXPO), temperatura ou fonte."
            $counts.hardware++
        } else {
            $cause = 'Perda repentina de energia'
            $detail = 'Sem tela azul e sem botão: a energia simplesmente sumiu. Causas comuns: queda de luz, fonte (PSU) fraca ou com defeito, cabo/régua solta ou desligamento por temperatura.'
            $counts.power++
        }

        # Erros do Sistema nos 10 minutos antes da queda
        $before = @()
        [datetime]$ref = if ($crashAt) { [datetime]$crashAt } else { [datetime]$t }
        try {
            [datetime]$from = $ref.AddMinutes(-10)
            [datetime]$to = $ref.AddMinutes(1)
            $errs = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $from; EndTime = $to } -ErrorAction Stop |
                Where-Object { $_.Level -ge 1 -and $_.Level -le 3 -and $_.Id -ne 41 -and $_.Id -ne 6008 } | Select-Object -First 30)
            $before = @($errs | Group-Object ProviderName | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object {
                $name = $_.Name -replace '^Microsoft-Windows-', ''
                "$name ($($_.Count)x)"
            })
        } catch { }

        $items.Add(@{
            Time   = $(if ($crashAt) { $crashAt.ToString('dd/MM HH:mm') } else { $t.ToString('dd/MM HH:mm') + ' (ao religar)' })
            Cause  = $cause
            Detail = $detail
            Before = ($before -join ', ')
        })
    }

    $dumps = @()
    try { $dumps = @(Get-ChildItem -LiteralPath "$env:SystemRoot\Minidump" -Filter *.dmp -ErrorAction Stop | Sort-Object LastWriteTime -Descending) } catch { }

    # Conclusão geral
    $total = $items.Count
    $advice = New-Object System.Collections.Generic.List[string]
    if ($total -eq 0) {
        $summary = "Nenhum desligamento inesperado nos últimos $Days dias."
    } else {
        $top = ($counts.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        switch ($top) {
            'power' {
                $summary = 'A maioria das quedas foi perda repentina de energia, sem tela azul.'
                $advice.Add('Teste outra tomada ou ligue sem a régua/filtro de linha. Se houver queda de luz no bairro, um nobreak resolve.')
                $advice.Add('Veja as temperaturas em jogo (HWiNFO ou o software da placa). CPU acima de 95 °C ou GPU acima de 90 °C podem desligar o PC.')
                $advice.Add('Se acontece só em jogos pesados, a fonte (PSU) pode não estar aguentando os picos da placa de vídeo.')
            }
            'bsod' {
                $summary = 'As quedas foram telas azuis. O código de cada uma aponta a causa provável.'
                $advice.Add('Atualize o driver de vídeo e o chipset pelo site do fabricante.')
                $advice.Add('Se usa XMP/EXPO ou overclock, teste com os valores padrão da BIOS.')
                $advice.Add('Rode a ferramenta Reparar arquivos do Windows na aba Ferramentas.')
            }
            'button' {
                $summary = 'As quedas foram desligamentos forçados pelo botão.'
                $advice.Add('Se o PC congelou antes, o problema é o travamento: atualize drivers de vídeo e chipset e confira as temperaturas.')
            }
            'sleep' {
                $summary = 'O PC falhou ao voltar da suspensão.'
                $advice.Add('Atualize BIOS, chipset e driver de vídeo. Como teste, desative a suspensão híbrida nas opções de energia.')
            }
            'hardware' {
                $summary = 'O Windows registrou erros de hardware antes das quedas.'
                $advice.Add('Volte a BIOS para os valores padrão (sem XMP/EXPO, sem overclock ou undervolt) e veja se para.')
                $advice.Add('Teste a RAM com o Diagnóstico de Memória do Windows (mdsched.exe).')
            }
        }
    }
    if ($dumps.Count -gt 0) { $advice.Add("Há $($dumps.Count) arquivo(s) de despejo em $env:SystemRoot\Minidump. O WhoCrashed ou o WinDbg lê esses arquivos e aponta o driver exato.") }
    Write-AstraLog "Análise concluída: $total desligamento(s) inesperado(s) analisado(s)." 'OK'
    return @{ Summary = $summary; Advice = $advice.ToArray(); Items = $items.ToArray(); Total = $total; Dumps = $dumps.Count }
}
# ===== src\core\Autoruns.ps1 =====
# Astra Cleaner Optimizations - inicialização avançada (no estilo do Autoruns)
# Lista tudo o que roda sozinho: programas (Run e pasta Inicializar), tarefas agendadas,
# serviços, drivers e pontos avançados (Winlogon, IFEO, AppInit). Nada é apagado:
# programas usam StartupApproved, tarefas são desativadas e serviços vão para Manual,
# com o modo original salvo em autoruns.json para religar exatamente como estava.

function Resolve-AstraCommandPath {
    param([string]$Command)
    if (-not $Command) { return $null }
    try {
        $cmd = [Environment]::ExpandEnvironmentVariables($Command.Trim())
        if ($cmd.StartsWith('\??\')) { $cmd = $cmd.Substring(4) }
        if ($cmd -match '^\\SystemRoot\\') { $cmd = $cmd -replace '^\\SystemRoot', $env:SystemRoot }
        if ($cmd -match '^(?i)system32\\') { $cmd = Join-Path $env:SystemRoot $cmd }
        $path = $null
        if ($cmd.StartsWith('"')) {
            $end = $cmd.IndexOf('"', 1)
            if ($end -gt 1) { $path = $cmd.Substring(1, $end - 1) }
        } elseif ($cmd -match '^(.+?\.(exe|dll|sys|lnk|bat|cmd|com|scr|ps1|vbs|js))(\s|,|$)') { $path = $Matches[1] }
        else { $path = ($cmd -split '\s')[0] }
        if ($path -and -not [IO.Path]::IsPathRooted($path)) {
            foreach ($dir in @("$env:SystemRoot\System32", $env:SystemRoot)) {
                $try = Join-Path $dir $path
                if (Test-Path -LiteralPath $try) { return $try }
                if (Test-Path -LiteralPath "$try.exe") { return "$try.exe" }
            }
        }
        return $path
    } catch { return $null }
}

function Get-AstraFileInfo {
    param([string]$Path)
    $info = @{ Exists = $false; Company = ''; Signed = $null; Signer = ''; Microsoft = $false }
    if (-not $Path) { return $info }
    if (-not $global:AstraFileCache) { $global:AstraFileCache = @{} }
    $ck = $Path.ToLowerInvariant()
    if ($global:AstraFileCache.ContainsKey($ck)) { return $global:AstraFileCache[$ck] }
    $global:AstraFileCache[$ck] = $info
    try {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $info }
        $info.Exists = $true
        $vi = (Get-Item -LiteralPath $Path -Force).VersionInfo
        if ($vi.CompanyName) { $info.Company = $vi.CompanyName.Trim() }
        $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
        $info.Signed = ($sig.Status -eq 'Valid')
        if ($sig.SignerCertificate) {
            $cn = $sig.SignerCertificate.Subject
            if ($cn -match 'CN="?([^,"]+)') { $info.Signer = $Matches[1] }
        }
        $info.Microsoft = ($info.Signer -match '^Microsoft') -or ($info.Signed -and $info.Company -match '^Microsoft')
    } catch { }
    return $info
}

function Get-AstraAutorunsStatePath { return (Join-Path (Get-AstraDataPath) 'autoruns.json') }

function Get-AstraAutorunsState {
    $p = Get-AstraAutorunsStatePath
    $h = @{}
    try {
        if (Test-Path -LiteralPath $p) {
            $o = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($pr in $o.PSObject.Properties) { $h[$pr.Name] = [string]$pr.Value }
        }
    } catch { }
    return $h
}

function Save-AstraAutorunsState {
    param($State)
    $p = Get-AstraAutorunsStatePath
    ([pscustomobject]$State | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8
}

function New-AstraAutorun {
    param([string]$Kind, [string]$Name, [string]$Command, [string]$Location, [bool]$Enabled, [bool]$CanToggle = $true, [string]$Note = '', $Extra = @{})
    $path = Resolve-AstraCommandPath $Command
    $fi = Get-AstraFileInfo $path
    $h = @{
        Kind = $Kind; Name = $Name; Command = $Command; Location = $Location; Enabled = $Enabled; CanToggle = $CanToggle
        Path = $path; Exists = $fi.Exists; Company = $fi.Company; Signed = $fi.Signed; Signer = $fi.Signer; Microsoft = $fi.Microsoft; Note = $Note
    }
    foreach ($k in $Extra.Keys) { $h[$k] = $Extra[$k] }
    return $h
}

function Get-AstraAutoruns {
    $list = New-Object System.Collections.Generic.List[object]

    Write-AstraLog 'Inicialização: lendo programas (Run e pasta Inicializar)...'
    foreach ($e in @(Get-AstraStartupEntries)) {
        $loc = if ($e.Approved -match 'StartupFolder') { "Pasta Inicializar ($($e.Scope))" } else { "Registro Run ($($e.Scope))" }
        $list.Add((New-AstraAutorun -Kind 'program' -Name $e.Name -Command $e.Command -Location $loc -Enabled ([bool]$e.Enabled) -Extra @{ Approved = $e.Approved; ValueName = $e.ValueName }))
    }
    # RunOnce: só exibe (roda uma vez e some)
    foreach ($ro in 'HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce', 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce') {
        $r = Get-AstraRegBase $ro
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try { foreach ($n in $key.GetValueNames()) { if ($n) { $list.Add((New-AstraAutorun -Kind 'program' -Name $n -Command ([string]$key.GetValue($n)) -Location 'RunOnce (roda uma vez no próximo login)' -Enabled $true -CanToggle $false)) } } }
                finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }

    Write-AstraLog 'Inicialização: lendo tarefas agendadas...'
    try {
        foreach ($t in @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskPath -notlike '\Microsoft\*' })) {
            $act = @($t.Actions | Where-Object { $_.Execute }) | Select-Object -First 1
            if (-not $act) { continue }
            $trig = @($t.Triggers | ForEach-Object { $_.CimClass.CimClassName })
            $when = @()
            if ($trig -contains 'MSFT_TaskLogonTrigger') { $when += 'ao fazer login' }
            if ($trig -contains 'MSFT_TaskBootTrigger') { $when += 'ao ligar o PC' }
            if ($trig -contains 'MSFT_TaskDailyTrigger' -or $trig -contains 'MSFT_TaskTimeTrigger' -or $trig -contains 'MSFT_TaskWeeklyTrigger') { $when += 'por horário' }
            if ($trig -contains 'MSFT_TaskIdleTrigger') { $when += 'com o PC ocioso' }
            if (-not $when) { $when = @('por evento') }
            $cmd = if ($act.Arguments) { "`"$($act.Execute)`" $($act.Arguments)" } else { [string]$act.Execute }
            $list.Add((New-AstraAutorun -Kind 'task' -Name $t.TaskName -Command $cmd -Location ("Tarefa agendada $($t.TaskPath) · roda " + ($when -join ', ')) -Enabled ($t.State -ne 'Disabled') -Extra @{ TaskPath = $t.TaskPath; TaskName = $t.TaskName }))
        }
    } catch { Write-AstraLog "Tarefas agendadas: $($_.Exception.Message)" 'AVISO' }

    Write-AstraLog 'Inicialização: lendo serviços...'
    $saved = Get-AstraAutorunsState
    try {
        foreach ($s in @(Get-CimInstance Win32_Service -ErrorAction Stop)) {
            $isAuto = $s.StartMode -eq 'Auto'
            $wasAuto = $saved.ContainsKey("svc:$($s.Name)")
            if (-not $isAuto -and -not $wasAuto) { continue }
            $item = New-AstraAutorun -Kind 'service' -Name $s.DisplayName -Command ([string]$s.PathName) -Location "Serviço $($s.Name) · $(if ($isAuto) { 'Automático' } else { 'Manual (desligado pelo Astra)' })" -Enabled $isAuto -Extra @{ ServiceName = $s.Name }
            if ($item.Microsoft -or ([string]$s.PathName -match '(?i)\\Windows\\System32\\svchost\.exe' -and -not $wasAuto)) { $item.Microsoft = $true }
            $list.Add($item)
        }
    } catch { Write-AstraLog "Serviços: $($_.Exception.Message)" 'AVISO' }

    Write-AstraLog 'Inicialização: lendo drivers...'
    try {
        foreach ($d in @(Get-CimInstance Win32_SystemDriver -ErrorAction Stop | Where-Object { $_.StartMode -in 'Boot', 'System', 'Auto' })) {
            $list.Add((New-AstraAutorun -Kind 'driver' -Name $d.DisplayName -Command ([string]$d.PathName) -Location "Driver $($d.Name) · início $($d.StartMode)" -Enabled $true -CanToggle $false -Note 'Drivers não podem ser desligados por aqui: um driver errado pode impedir o Windows de ligar.'))
        }
    } catch { }

    Write-AstraLog 'Inicialização: verificando pontos avançados...'
    $wl = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    $shell = [string](Get-AstraRegValue -Path $wl -Name 'Shell').Value
    if ($shell -and $shell.Trim().ToLower() -ne 'explorer.exe') {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'Winlogon Shell alterado' -Command $shell -Location $wl -Enabled $true -CanToggle $false -Note 'O normal é explorer.exe. Um valor diferente pode ser malware ou um programa de personalização.' -Extra @{ Suspicious = $true }))
    }
    $ui = [string](Get-AstraRegValue -Path $wl -Name 'Userinit').Value
    if ($ui -and ($ui.Trim().TrimEnd(',').ToLower() -notmatch '^[a-z]:\\windows\\system32\\userinit\.exe$')) {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'Winlogon Userinit alterado' -Command $ui -Location $wl -Enabled $true -CanToggle $false -Note 'O normal é só C:\Windows\system32\userinit.exe. Programas extras aqui rodam em todo login e é um truque comum de malware.' -Extra @{ Suspicious = $true }))
    }
    foreach ($ifeoRoot in 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options') {
        $r = Get-AstraRegBase $ifeoRoot
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try {
                    foreach ($sub in $key.GetSubKeyNames()) {
                        $sk = $key.OpenSubKey($sub, $false)
                        if (-not $sk) { continue }
                        try {
                            $dbg = [string]$sk.GetValue('Debugger')
                            if ($dbg) { $list.Add((New-AstraAutorun -Kind 'advanced' -Name "Desvio ao abrir $sub" -Command $dbg -Location "IFEO\$sub" -Enabled $true -CanToggle $false -Note "Quando $sub é aberto, o Windows abre este programa no lugar. Às vezes é legítimo (Process Explorer), às vezes é malware." -Extra @{ Suspicious = $true })) }
                        } finally { $sk.Close() }
                    }
                } finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }
    $ai = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows'
    $dlls = [string](Get-AstraRegValue -Path $ai -Name 'AppInit_DLLs').Value
    $load = (Get-AstraRegValue -Path $ai -Name 'LoadAppInit_DLLs').Value
    if ($dlls.Trim() -and [int]$load -eq 1) {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'AppInit_DLLs ativo' -Command $dlls -Location $ai -Enabled $true -CanToggle $false -Note 'DLLs carregadas dentro de quase todos os programas. Muito raro em uso legítimo hoje.' -Extra @{ Suspicious = $true }))
    }

    Write-AstraLog "Inicialização: $($list.Count) itens encontrados." 'OK'
    return $list.ToArray()
}

# Liga/desliga um item. Retorna $true se deu certo.
function Set-AstraAutorunEnabled {
    param([Parameter(Mandatory)]$Item, [bool]$Enabled)
    switch ($Item.Kind) {
        'program' { Set-AstraStartupEnabled -Approved $Item.Approved -ValueName $Item.ValueName -Enabled $Enabled }
        'task' {
            if ($Enabled) { Enable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
            else { Disable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
        }
        'service' {
            $st = Get-AstraAutorunsState
            $key = "svc:$($Item.ServiceName)"
            if ($Enabled) {
                $orig = if ($st.ContainsKey($key)) { $st[$key] } else { 'Automatic' }
                Set-AstraServiceStartup -Name $Item.ServiceName -Startup $orig
                [void]$st.Remove($key)
            } else {
                $cur = Get-AstraServiceStartup -Name $Item.ServiceName
                if (-not $st.ContainsKey($key)) { $st[$key] = $(if ($cur) { $cur } else { 'Automatic' }) }
                Set-AstraServiceStartup -Name $Item.ServiceName -Startup 'Manual'
            }
            Save-AstraAutorunsState $st
        }
        default { throw 'Este item não pode ser alterado por aqui.' }
    }
    return $true
}
# ===== src\core\Apps.ps1 =====
# Astra Cleaner Optimizations - programas
# winget (atualizar e instalar), apps que vêm com o Windows e desinstalação com limpeza de restos.
# Restos encontrados nunca são apagados sem o usuário marcar: pastas vão para a Lixeira e
# chaves do registro são exportadas para um .reg antes de serem removidas.

# ---------- winget ----------
function Get-AstraWingetPath {
    $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $p) { return $p }
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    # Instalado, mas sem o atalho no PATH (comum quando o Astra roda como administrador)
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
        if ($pkg) {
            $exe = Join-Path $pkg.InstallLocation 'winget.exe'
            if (Test-Path -LiteralPath $exe) { return $exe }
        }
    } catch { }
    return $null
}

# Estado: ok / missing / broken
function Test-AstraWinget {
    # Testa o atalho do usuário e também o executável dentro do pacote
    $cands = @()
    $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $alias) { $cands += $alias }
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { $cands += $c.Source }
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
        if ($pkg) { $exe = Join-Path $pkg.InstallLocation 'winget.exe'; if (Test-Path -LiteralPath $exe) { $cands += $exe } }
    } catch { }
    $cands = @($cands | Select-Object -Unique)
    if ($cands.Count -eq 0) { return @{ State = 'missing'; Version = '' } }
    foreach ($wg in $cands) {
        try {
            $out = @(& $wg --version 2>&1 | ForEach-Object { [string]$_ })
            $v = @($out | Where-Object { $_ -match 'v?\d+\.\d+\.\d+' }) | Select-Object -First 1
            if ($v) { $Script:AstraWingetExe = $wg; return @{ State = 'ok'; Version = $v.Trim(); Path = $wg } }
        } catch { }
    }
    return @{ State = 'broken'; Version = ''; Path = $cands[0] }
}

function Get-AstraFileFromWeb {
    param([string]$Url, [string]$OutFile)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $wc = New-Object Net.WebClient
    $wc.Headers['User-Agent'] = 'AstraCleaner'
    try { $wc.DownloadFile($Url, $OutFile) } finally { $wc.Dispose() }
    if (-not (Test-Path -LiteralPath $OutFile) -or (Get-Item -LiteralPath $OutFile).Length -lt 10KB) { throw "Download incompleto: $Url" }
}

# Instala ou repara o winget direto do GitHub oficial da Microsoft (não depende da Store nem do Windows Update)
function Install-AstraWinget {
    $before = Test-AstraWinget
    # O instalador de pacotes precisa destes serviços
    foreach ($svc in 'AppXSvc', 'ClipSVC', 'StateRepository') {
        $st = Get-AstraServiceStartup -Name $svc
        if ($st -eq 'Disabled') {
            Write-AstraLog "winget: o serviço $svc estava desativado; colocando em Manual para poder instalar."
            try { Set-AstraServiceStartup -Name $svc -Startup 'Manual' } catch { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        }
    }
    if ($before.State -eq 'broken') {
        Write-AstraLog 'winget: tentando reparar o registro do pacote...'
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        if ((Test-AstraWinget).State -eq 'ok') {
            try { & (Get-AstraWingetPath) source reset --force 2>&1 | Out-Null } catch { }
            Write-AstraLog 'winget reparado.' 'OK'
            return 'O winget foi reparado e está funcionando.'
        }
    }
    $arch = switch ($env:PROCESSOR_ARCHITECTURE) { 'ARM64' { 'arm64' } 'x86' { 'x86' } default { 'x64' } }
    $dir = Get-AstraSecureDir -Name 'winget'
    $base = 'https://github.com/microsoft/winget-cli/releases/latest/download'
    Write-AstraLog 'winget: baixando dependências do GitHub da Microsoft...'
    $zip = Join-Path $dir 'deps.zip'
    Get-AstraFileFromWeb "$base/DesktopAppInstaller_Dependencies.zip" $zip
    Write-AstraLog 'winget: baixando o instalador (cerca de 200 MB, pode demorar)...'
    $bundle = Join-Path $dir 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle'
    Get-AstraFileFromWeb "$base/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle" $bundle
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $dir 'deps') -Force
    foreach ($appx in @(Get-ChildItem -LiteralPath (Join-Path $dir "deps\$arch") -Filter *.appx -ErrorAction SilentlyContinue)) {
        Write-AstraLog "winget: instalando $($appx.Name)..."
        try { Add-AppxPackage -Path $appx.FullName -ErrorAction Stop }
        catch {
            if ($_.Exception.Message -match '0x80073D06|versão superior|higher version') { Write-AstraLog '  já existe uma versão igual ou mais nova.' }
            else { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        }
    }
    Write-AstraLog 'winget: instalando o App Installer...'
    Add-AppxPackage -Path $bundle -ForceApplicationShutdown -ErrorAction Stop
    # O atalho winget.exe é criado pelo Windows alguns segundos depois; registrar de novo força a criação
    try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch { }
    Write-AstraLog 'winget: aguardando o Windows ativar o comando...'
    $after = $null
    for ($i = 0; $i -lt 20; $i++) {
        $after = Test-AstraWinget
        if ($after.State -eq 'ok') { break }
        Start-Sleep -Milliseconds 1500
    }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    if ($after.State -eq 'ok') {
        try { & $after.Path source reset --force 2>&1 | Out-Null } catch { }
        Write-AstraLog "winget instalado: $($after.Version)" 'OK'
        return "winget $($after.Version) instalado e funcionando."
    }
    Write-AstraLog "winget: pacote instalado, mas o comando ainda não respondeu (estado: $($after.State))." 'AVISO'
    return 'O pacote foi instalado, mas o winget ainda não respondeu. Clique em Reparar winget; se continuar, feche e abra o Astra de novo.'
}

function Invoke-AstraWinget {
    param([string[]]$Arguments)
    $t = Test-AstraWinget
    $wg = if ($t.State -eq 'ok') { $t.Path } else { Get-AstraWingetPath }
    if (-not $wg) { throw 'O winget não está instalado. Use o botão Instalar winget na aba Programas.' }
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $out = & $wg @Arguments 2>&1 | ForEach-Object { [string]$_ }
        return @{ Lines = @($out); Code = $LASTEXITCODE }
    } finally { [Console]::OutputEncoding = $prev }
}

# Lê a tabela de texto do winget (cabeçalho + linha de traços), independente do idioma
function ConvertFrom-AstraWingetTable {
    param([string[]]$Lines)
    $rows = @()
    $clean = @($Lines | ForEach-Object { (([string]$_) -split "`r")[-1] -replace '^.*\x08', '' } | ForEach-Object { if ($_.Trim().Length -le 2) { '' } else { $_ } })
    $dash = -1
    for ($i = 1; $i -lt $clean.Count; $i++) { if ($clean[$i] -match '^-{10,}') { $dash = $i; break } }
    if ($dash -lt 1) { return @() }
    $header = $clean[$dash - 1]
    $starts = @()
    $m = [regex]::Matches($header, '(?<=^|\s)\S')
    foreach ($x in $m) { $starts += $x.Index }
    if ($starts.Count -lt 3) { return @() }
    for ($i = $dash + 1; $i -lt $clean.Count; $i++) {
        $l = $clean[$i]
        if (-not $l.Trim()) { continue }
        if ($l.Length -lt $starts[1] + 2) { continue }
        if ($l -match '^\d+ (upgrades?|atualiza)' -or $l -match '^\d+ pacote') { break }
        $cols = @()
        for ($c = 0; $c -lt $starts.Count; $c++) {
            $a = $starts[$c]
            $b = if ($c + 1 -lt $starts.Count) { $starts[$c + 1] } else { $l.Length }
            if ($a -ge $l.Length) { $cols += ''; continue }
            $b = [math]::Min($b, $l.Length)
            $cols += $l.Substring($a, $b - $a).Trim()
        }
        $rows += , $cols
    }
    return $rows
}

function Get-AstraWingetUpgrades {
    Write-AstraLog 'Programas: procurando atualizações pelo winget...'
    $r = Invoke-AstraWinget @('upgrade', '--include-unknown', '--accept-source-agreements', '--disable-interactivity')
    $list = @()
    foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
        if ($c.Count -lt 4 -or -not $c[1] -or $c[1] -match '\s') { continue }
        $list += @{ Name = $c[0]; Id = $c[1]; Version = $c[2]; Available = $c[3] }
    }
    Write-AstraLog "Programas: $($list.Count) atualização(ões) disponível(is)." 'OK'
    return $list
}

function Get-AstraWingetSearch {
    param([string]$Query)
    $r = Invoke-AstraWinget @('search', $Query, '--accept-source-agreements', '--disable-interactivity', '--source', 'winget')
    $list = @()
    foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
        if ($c.Count -lt 3 -or -not $c[1] -or $c[1] -match '\s') { continue }
        $list += @{ Name = $c[0]; Id = $c[1]; Version = $c[2] }
    }
    return ($list | Select-Object -First 40)
}

function Invoke-AstraWingetInstall {
    param([string[]]$Ids, [switch]$Upgrade)
    $ok = 0; $fail = 0
    foreach ($id in $Ids) {
        Write-AstraLog "$(if ($Upgrade) { 'Atualizando' } else { 'Instalando' }): $id..."
        $verb = if ($Upgrade) { 'upgrade' } else { 'install' }
        $r = Invoke-AstraWinget @($verb, '--id', $id, '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        $tail = @($r.Lines | Where-Object { $_.Trim() -and $_ -notmatch '^[\s\-\\|/█▒]*$' -and $_ -notmatch '\d+(\.\d+)? (KB|MB|GB) /' }) | Select-Object -Last 1
        if ($r.Code -eq 0) { $ok++; Write-AstraLog "  $id : concluído." 'OK' }
        else { $fail++; Write-AstraLog "  $id : $tail (código $($r.Code))" 'AVISO' }
    }
    Write-AstraLog "Winget: $ok concluído(s), $fail com problema." 'OK'
    return @{ Ok = $ok; Fail = $fail }
}

function Get-AstraWingetCatalog {
    return @(
        @{ Id = 'Google.Chrome'; Name = 'Google Chrome'; Group = 'Navegadores' }
        @{ Id = 'Mozilla.Firefox'; Name = 'Firefox'; Group = 'Navegadores' }
        @{ Id = 'Brave.Brave'; Name = 'Brave'; Group = 'Navegadores' }
        @{ Id = 'Opera.OperaGX'; Name = 'Opera GX'; Group = 'Navegadores' }
        @{ Id = 'Valve.Steam'; Name = 'Steam'; Group = 'Jogos' }
        @{ Id = 'EpicGames.EpicGamesLauncher'; Name = 'Epic Games'; Group = 'Jogos' }
        @{ Id = 'ElectronicArts.EADesktop'; Name = 'EA app'; Group = 'Jogos' }
        @{ Id = 'Ubisoft.Connect'; Name = 'Ubisoft Connect'; Group = 'Jogos' }
        @{ Id = 'Discord.Discord'; Name = 'Discord'; Group = 'Comunicação' }
        @{ Id = 'Telegram.TelegramDesktop'; Name = 'Telegram'; Group = 'Comunicação' }
        @{ Id = 'Zoom.Zoom'; Name = 'Zoom'; Group = 'Comunicação' }
        @{ Id = 'Spotify.Spotify'; Name = 'Spotify'; Group = 'Mídia' }
        @{ Id = 'VideoLAN.VLC'; Name = 'VLC'; Group = 'Mídia' }
        @{ Id = 'OBSProject.OBSStudio'; Name = 'OBS Studio'; Group = 'Mídia' }
        @{ Id = 'ShareX.ShareX'; Name = 'ShareX'; Group = 'Mídia' }
        @{ Id = '7zip.7zip'; Name = '7-Zip'; Group = 'Utilitários' }
        @{ Id = 'RARLab.WinRAR'; Name = 'WinRAR'; Group = 'Utilitários' }
        @{ Id = 'Microsoft.PowerToys'; Name = 'PowerToys'; Group = 'Utilitários' }
        @{ Id = 'qBittorrent.qBittorrent'; Name = 'qBittorrent'; Group = 'Utilitários' }
        @{ Id = 'Notepad++.Notepad++'; Name = 'Notepad++'; Group = 'Utilitários' }
        @{ Id = 'TheDocumentFoundation.LibreOffice'; Name = 'LibreOffice'; Group = 'Utilitários' }
        @{ Id = 'REALiX.HWiNFO'; Name = 'HWiNFO (temperaturas)'; Group = 'Hardware' }
        @{ Id = 'CPUID.CPU-Z'; Name = 'CPU-Z'; Group = 'Hardware' }
        @{ Id = 'TechPowerUp.GPU-Z'; Name = 'GPU-Z'; Group = 'Hardware' }
        @{ Id = 'Guru3D.Afterburner'; Name = 'MSI Afterburner'; Group = 'Hardware' }
        @{ Id = 'CrystalDewWorld.CrystalDiskInfo'; Name = 'CrystalDiskInfo'; Group = 'Hardware' }
        @{ Id = 'Malwarebytes.Malwarebytes'; Name = 'Malwarebytes'; Group = 'Segurança' }
        @{ Id = 'Microsoft.VisualStudioCode'; Name = 'VS Code'; Group = 'Desenvolvimento' }
        @{ Id = 'Git.Git'; Name = 'Git'; Group = 'Desenvolvimento' }
        @{ Id = 'Python.Python.3.12'; Name = 'Python 3.12'; Group = 'Desenvolvimento' }
        @{ Id = 'OpenJS.NodeJS.LTS'; Name = 'Node.js LTS'; Group = 'Desenvolvimento' }
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Name = 'Visual C++ 2015-2022 (x64)'; Group = 'Componentes' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.8'; Name = '.NET Desktop Runtime 8'; Group = 'Componentes' }
    )
}

# ---------- Apps que vêm com o Windows ----------
function Get-AstraBloatCatalog {
    return @(
        @{ Pkg = 'Microsoft.BingNews'; Name = 'Notícias'; Note = 'Feed de notícias da Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.BingWeather'; Name = 'Clima'; Note = 'App de previsão do tempo.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.BingSearch'; Name = 'Pesquisa do Bing'; Note = 'Integração do Bing com a pesquisa.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.GetHelp'; Name = 'Obter Ajuda'; Note = 'Atalho para o suporte online.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Getstarted'; Name = 'Dicas'; Note = 'Dicas de uso do Windows.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MicrosoftSolitaireCollection'; Name = 'Paciência (Solitaire)'; Note = 'Jogos de cartas com anúncios.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MicrosoftOfficeHub'; Name = 'Microsoft 365 (Office Hub)'; Note = 'Atalho/propaganda do Office. Não remove o Office instalado.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.People'; Name = 'Pessoas'; Note = 'Contatos.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.SkypeApp'; Name = 'Skype'; Note = 'Descontinuado pela Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Todos'; Name = 'To Do'; Note = 'Lista de tarefas.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsFeedbackHub'; Name = 'Hub de Feedback'; Note = 'Envio de sugestões à Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsMaps'; Name = 'Mapas'; Note = 'Mapas offline.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.ZuneVideo'; Name = 'Filmes e TV'; Note = 'Player de vídeo antigo.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.YourPhone'; Name = 'Vincular ao Celular'; Note = 'Fica rodando em segundo plano para sincronizar com o celular.'; Safe = $true; Rec = 'media'; Perf = 'medio' }
        @{ Pkg = 'Clipchamp.Clipchamp'; Name = 'Clipchamp'; Note = 'Editor de vídeo online.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'MicrosoftTeams'; Name = 'Teams (pessoal)'; Note = 'Chat do Teams que vem no Windows 11. Abre junto com o Windows e fica na memória.'; Safe = $true; Rec = 'alta'; Perf = 'medio' }
        @{ Pkg = 'MSTeams'; Name = 'Teams'; Note = 'Abre junto com o Windows e usa bastante RAM. Remova só se não usa o Teams.'; Safe = $true; Rec = 'media'; Perf = 'medio' }
        @{ Pkg = 'Microsoft.549981C3F5F10'; Name = 'Cortana'; Note = 'Assistente descontinuada.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.MixedReality.Portal'; Name = 'Portal de Realidade Misturada'; Note = 'Só para óculos de RV do Windows.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Microsoft3DViewer'; Name = 'Visualizador 3D'; Note = 'Visualizador de modelos 3D.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MSPaint'; Name = 'Paint 3D'; Note = 'Não é o Paint clássico.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Office.OneNote'; Name = 'OneNote (app da Store)'; Note = 'Versão antiga do OneNote.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsSoundRecorder'; Name = 'Gravador de Som'; Note = 'Gravador de áudio.'; Safe = $true; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsAlarms'; Name = 'Alarmes e Relógio'; Note = 'Alarmes, timer e relógio mundial.'; Safe = $true; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.PowerAutomateDesktop'; Name = 'Power Automate'; Note = 'Automação de tarefas.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'MicrosoftCorporationII.QuickAssist'; Name = 'Assistência Rápida'; Note = 'Acesso remoto. Golpistas costumam usar.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.OutlookForWindows'; Name = 'Outlook (novo)'; Note = 'Remova se usa outro app de e-mail.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'microsoft.windowscommunicationsapps'; Name = 'Email e Calendário'; Note = 'Apps antigos de e-mail.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Copilot'; Name = 'Copilot'; Note = 'Assistente de IA.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Windows.DevHome'; Name = 'Dev Home'; Note = 'Painel para programadores.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.ZuneMusic'; Name = 'Media Player / Groove'; Note = 'No Windows 11 é o Media Player padrão. Remova só se usa outro player.'; Safe = $false; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.GamingApp'; Name = 'Xbox'; Note = 'Necessário para Game Pass no PC.'; Safe = $false; Rec = 'nao'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.XboxApp'; Name = 'Xbox Console Companion'; Note = 'App antigo do Xbox.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.XboxGamingOverlay'; Name = 'Xbox Game Bar'; Note = 'Win+G. Alguns jogos usam para captura e conquistas.'; Safe = $false; Rec = 'baixa'; Perf = 'baixo' }
        @{ Pkg = 'SpotifyAB.SpotifyMusic'; Name = 'Spotify (pré-instalado)'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'king.com.CandyCrushSaga'; Name = 'Candy Crush Saga'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'king.com.CandyCrushSodaSaga'; Name = 'Candy Crush Soda'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Disney.37853FC22B2CE'; Name = 'Disney+'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Facebook.Facebook'; Name = 'Facebook'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'BytedancePte.Ltd.TikTok'; Name = 'TikTok'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
    )
}

function Get-AstraBloatInstalled {
    Write-AstraLog 'Programas: verificando apps que vêm com o Windows...'
    $installed = @{}
    try { foreach ($p in @(Get-AppxPackage -AllUsers -ErrorAction Stop)) { $installed[$p.Name] = $p } }
    catch { foreach ($p in @(Get-AppxPackage -ErrorAction SilentlyContinue)) { $installed[$p.Name] = $p } }
    $prov = @{}
    try { foreach ($p in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)) { $prov[$p.DisplayName] = $true } } catch { }
    $list = @()
    foreach ($b in (Get-AstraBloatCatalog)) {
        if ($installed.ContainsKey($b.Pkg) -or $prov.ContainsKey($b.Pkg)) {
            $x = $b.Clone()
            $x.Version = if ($installed.ContainsKey($b.Pkg)) { [string]$installed[$b.Pkg].Version } else { '' }
            $list += $x
        }
    }
    $order = @{ alta = 0; media = 1; baixa = 2; nao = 3 }
    return @($list | Sort-Object { $order[$_.Rec] }, { $_.Name })
}

function Remove-AstraBloat {
    param([string[]]$Packages)
    $ok = 0; $fail = 0
    foreach ($name in $Packages) {
        Write-AstraLog "Removendo app: $name..."
        $err = $null
        $fams = @()
        try {
            $pk = @(Get-AppxPackage -AllUsers -Name $name -ErrorAction SilentlyContinue)
            if (-not $pk) { $pk = @(Get-AppxPackage -Name $name -ErrorAction SilentlyContinue) }
            foreach ($p in $pk) {
                $fams += $p.PackageFamilyName
                try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop }
                catch { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
            }
        } catch { $err = $_.Exception.Message }
        # Remove também a cópia "provisionada", senão o app volta para novos usuários
        try { Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $name } | ForEach-Object { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop | Out-Null } } catch { }
        # Restos: dados locais do app na pasta do usuário
        foreach ($f in ($fams | Select-Object -Unique)) {
            $d = Join-Path $env:LOCALAPPDATA "Packages\$f"
            if (Test-Path -LiteralPath $d) { try { Remove-AstraToRecycle -Path $d; Write-AstraLog "  Restos enviados para a Lixeira: $d" } catch { } }
        }
        if ($err) { $fail++; Write-AstraLog "  $name : $err" 'AVISO' } else { $ok++; Write-AstraLog "  $name removido." 'OK' }
    }
    Write-AstraLog "Apps removidos: $ok. Com problema: $fail. Eles podem ser reinstalados pela Microsoft Store." 'OK'
    return @{ Ok = $ok; Fail = $fail }
}

# ---------- Programas instalados (Win32) ----------
function Get-AstraInstalledPrograms {
    Write-AstraLog 'Programas: lendo programas instalados...'
    $roots = @(
        @{ Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Todos' }
        @{ Path = 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Todos (32 bits)' }
        @{ Path = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Usuário' }
    )
    $seen = @{}
    $list = @()
    foreach ($root in $roots) {
        $r = Get-AstraRegBase $root.Path
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if (-not $key) { continue }
            try {
                foreach ($sub in $key.GetSubKeyNames()) {
                    $k = $key.OpenSubKey($sub, $false)
                    if (-not $k) { continue }
                    try {
                        $name = [string]$k.GetValue('DisplayName')
                        $un = [string]$k.GetValue('UninstallString')
                        if (-not $name -or -not $un) { continue }
                        if ([int]($k.GetValue('SystemComponent', 0)) -eq 1) { continue }
                        if ($k.GetValue('ParentKeyName')) { continue }
                        if ($name -match '^(Security Update|Update for|Hotfix)') { continue }
                        $dk = "$name|$([string]$k.GetValue('DisplayVersion'))"
                        if ($seen.ContainsKey($dk)) { continue }
                        $seen[$dk] = $true
                        $size = [int64]0
                        try { $size = [int64]$k.GetValue('EstimatedSize', 0) * 1KB } catch { }
                        $list += @{
                            Name = $name; Publisher = [string]$k.GetValue('Publisher'); Version = [string]$k.GetValue('DisplayVersion')
                            Location = [string]$k.GetValue('InstallLocation'); Uninstall = $un; Quiet = [string]$k.GetValue('QuietUninstallString')
                            Size = $size; RegKey = "$($root.Path)\$sub"; Scope = $root.Scope
                        }
                    } finally { $k.Close() }
                }
            } finally { $key.Close() }
        } finally { $r.Base.Close() }
    }
    Write-AstraLog "Programas: $($list.Count) encontrados." 'OK'
    return @($list | Sort-Object { $_.Name })
}

function Remove-AstraToRecycle {
    param([string]$Path)
    Add-Type -AssemblyName Microsoft.VisualBasic
    if (Test-Path -LiteralPath $Path -PathType Container) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    } elseif (Test-Path -LiteralPath $Path) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    }
}

function Split-AstraCommandLine {
    param([string]$Command)
    $c = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    if ($c.StartsWith('"')) {
        $end = $c.IndexOf('"', 1)
        return @($c.Substring(1, $end - 1), $c.Substring($end + 1).Trim())
    }
    if ($c -match '^(.+?\.exe)\s*(.*)$') { return @($Matches[1], $Matches[2]) }
    $sp = $c.IndexOf(' ')
    if ($sp -gt 0) { return @($c.Substring(0, $sp), $c.Substring($sp + 1)) }
    return @($c, '')
}

function Initialize-AstraWinNative {
    if ('AstraWin' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraWin {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
}
'@
}

function Invoke-AstraUninstall {
    param([Parameter(Mandatory)]$Program)
    # Fecha o próprio programa antes: muitos desinstaladores ficam parados esperando ele fechar (ex.: apps que ficam na bandeja)
    $loc = ([string]$Program.Location).TrimEnd('\')
    if ($loc.Length -gt 12 -and (Test-Path -LiteralPath $loc)) {
        $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -and $_.Path.StartsWith("$loc\", [StringComparison]::OrdinalIgnoreCase) } catch { $false } })
        if ($running.Count) {
            Write-AstraLog "  Fechando $($Program.Name), que estava aberto (o desinstalador travaria esperando)..."
            $running | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 1
        }
    }
    $cmd = $Program.Uninstall
    $quiet = $false
    if ($cmd -match '(?i)msiexec(\.exe)?\s+/[IX]\s*(\{[0-9A-F\-]+\})') { $parts = @('msiexec.exe', "/X$($Matches[2]) /passive /norestart"); $quiet = $true }
    elseif ($Program.Quiet) { $parts = Split-AstraCommandLine $Program.Quiet; $quiet = $true }
    else { $parts = Split-AstraCommandLine $cmd }
    Write-AstraLog "Desinstalando: $($Program.Name)$(if ($quiet) { ' (modo automático, sem perguntas)' } else { '. A janela do desinstalador vai aparecer na frente: siga os passos nela' })..."
    Initialize-AstraWinNative
    $before = @(Get-Process | ForEach-Object { $_.Id })
    $shown = @{}
    $bringFront = {
        param($procs)
        foreach ($x in @($procs)) {
            try { $x.Refresh(); $h = $x.MainWindowHandle } catch { continue }
            if ($h -ne [IntPtr]::Zero -and -not $shown.ContainsKey([int64]$h)) {
                $shown[[int64]$h] = $true
                [void][AstraWin]::ShowWindow($h, 9); [void][AstraWin]::BringWindowToTop($h); [void][AstraWin]::SetForegroundWindow($h)
            }
        }
    }
    $start = Get-Date
    $deadline = $start.AddMinutes(10)
    $hinted = $false
    try {
        $p = if ($parts[1]) { Start-Process -FilePath $parts[0] -ArgumentList $parts[1] -PassThru -ErrorAction Stop } else { Start-Process -FilePath $parts[0] -PassThru -ErrorAction Stop }
    } catch { Write-AstraLog "  Não foi possível abrir o desinstalador: $($_.Exception.Message)" 'ERRO'; return @{ Ran = $false } }
    # Espera o desinstalador e as cópias que ele cria na pasta temporária (NSIS, Inno), trazendo a janela para a frente
    while ((Get-Date) -lt $deadline) {
        $child = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.Id -and $_.Name -match '^(Au_|Un_|unins|uninst|_iu14D2N|Un\.|setup|msiexec)' })
        $alive = -not $p.HasExited
        if (-not $alive -and $child.Count -eq 0) { break }
        & $bringFront (@($p) + $child)
        if (-not $hinted -and ((Get-Date) - $start).TotalSeconds -gt 25) {
            $hinted = $true
            Write-AstraLog "  O desinstalador de $($Program.Name) está esperando você. Se não estiver vendo a janela, aperte Alt+Tab e procure por ela." 'AVISO'
        }
        Start-Sleep -Milliseconds 700
    }
    if ((Get-Date) -ge $deadline) { Write-AstraLog "  O desinstalador não terminou em 10 minutos. Deixei ele aberto: termine por ele ou feche a janela." 'AVISO' }
    Start-Sleep -Seconds 1
    $stillThere = [bool](Get-AstraRegValue -Path $Program.RegKey -Name 'DisplayName').Exists
    if ($stillThere) { Write-AstraLog "  O programa ainda aparece como instalado (desinstalação cancelada ou incompleta). Mesmo assim, vou procurar restos." 'AVISO' }
    else { Write-AstraLog "  Desinstalador concluído." 'OK' }
    return @{ Ran = $true; StillInstalled = $stillThere }
}

# Procura restos com regras conservadoras: o nome da pasta/chave precisa bater com o nome do programa
function Find-AstraLeftovers {
    param([Parameter(Mandatory)]$Program)
    Write-AstraLog "Procurando restos de $($Program.Name)..."
    $found = New-Object System.Collections.Generic.List[object]
    $base = ($Program.Name -replace '\s*[\(\[].*$', '' -replace '\s+v?\d+(\.\d+)+.*$', '' -replace '\s+(x64|x86|64-bit|32-bit)$', '').Trim()
    $pub = ([string]$Program.Publisher -replace ',?\s*(Inc\.?|LLC|Ltd\.?|Corp\.?|Corporation|GmbH|S\.?A\.?|Co\.?)$', '').Trim()
    $names = @($base) + @(($base -split '\s+')[0]) | Where-Object { $_ -and $_.Length -ge 4 } | Select-Object -Unique
    $block = '^(Microsoft|Windows|Common Files|Intel|AMD|NVIDIA|Google|Mozilla|Packages|Temp|Programs|Steam|Realtek|Adobe|Apple|Java|Oracle|Internet Explorer|WindowsApps|Microsoft\.NET|dotnet|System32|Users|Program Files)$'
    $names = @($names | Where-Object { $_ -notmatch $block })
    $isMatch = { param($n) foreach ($x in $names) { if ($n -ieq $x -or $n -ilike "$x *" -or $n -ieq ($x -replace '\s', '')) { return $true } }; return $false }

    # Pastas
    $roots = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:APPDATA, $env:LOCALAPPDATA, (Join-Path $env:LOCALAPPDATA 'Programs'), [Environment]::GetFolderPath('CommonDocuments')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
    if ($Program.Location -and (Test-Path -LiteralPath $Program.Location) -and $Program.Location.Length -gt 12 -and ($roots -notcontains $Program.Location.TrimEnd('\'))) {
        $found.Add(@{ Type = 'folder'; Path = $Program.Location.TrimEnd('\'); Exact = $true; Size = (Measure-AstraFolderSafe $Program.Location) })
    }
    foreach ($root in $roots) {
        foreach ($d in @(Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue)) {
            if (& $isMatch $d.Name) { $found.Add(@{ Type = 'folder'; Path = $d.FullName; Exact = ($d.Name -ieq $base); Size = (Measure-AstraFolderSafe $d.FullName) }); continue }
            if ($pub -and $d.Name -ieq $pub) {
                foreach ($dd in @(Get-ChildItem -LiteralPath $d.FullName -Directory -Force -ErrorAction SilentlyContinue)) {
                    if (& $isMatch $dd.Name) { $found.Add(@{ Type = 'folder'; Path = $dd.FullName; Exact = ($dd.Name -ieq $base); Size = (Measure-AstraFolderSafe $dd.FullName) }) }
                }
            }
        }
    }
    # Atalhos no Menu Iniciar
    foreach ($sm in @([Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('CommonPrograms'))) {
        if (-not $sm -or -not (Test-Path -LiteralPath $sm)) { continue }
        foreach ($it in @(Get-ChildItem -LiteralPath $sm -Force -ErrorAction SilentlyContinue)) {
            $n = [IO.Path]::GetFileNameWithoutExtension($it.Name)
            if (& $isMatch $n) { $found.Add(@{ Type = $(if ($it.PSIsContainer) { 'folder' } else { 'file' }); Path = $it.FullName; Exact = $true; Size = 0 }) }
        }
    }
    # Registro
    $regRoots = @('HKCU\Software', 'HKLM\SOFTWARE', 'HKLM\SOFTWARE\WOW6432Node')
    foreach ($rr in $regRoots) {
        $r = Get-AstraRegBase $rr
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if (-not $key) { continue }
            try {
                foreach ($sub in $key.GetSubKeyNames()) {
                    if (& $isMatch $sub) { $found.Add(@{ Type = 'reg'; Path = "$rr\$sub"; Exact = ($sub -ieq $base); Size = 0 }); continue }
                    if ($pub -and $sub -ieq $pub) {
                        $pk = $key.OpenSubKey($sub, $false)
                        if ($pk) { try { foreach ($s2 in $pk.GetSubKeyNames()) { if (& $isMatch $s2) { $found.Add(@{ Type = 'reg'; Path = "$rr\$sub\$s2"; Exact = ($s2 -ieq $base); Size = 0 }) } } } finally { $pk.Close() } }
                    }
                }
            } finally { $key.Close() }
        } finally { $r.Base.Close() }
    }
    if ((Get-AstraRegValue -Path $Program.RegKey -Name 'DisplayName').Exists) {
        $found.Add(@{ Type = 'reg'; Path = $Program.RegKey; Exact = $false; Size = 0; Note = 'Registro de desinstalação (só apague se o programa já foi removido)' })
    }
    $uniq = @{}
    $out = @()
    foreach ($f in $found) { $k = $f.Path.ToLowerInvariant(); if (-not $uniq.ContainsKey($k)) { $uniq[$k] = $true; $out += $f } }
    Write-AstraLog "Restos encontrados: $($out.Count)." 'OK'
    return $out
}

function Measure-AstraFolderSafe {
    param([string]$Path)
    $total = [int64]0
    try {
        $stack = New-Object System.Collections.Generic.Stack[string]
        $stack.Push($Path)
        $n = 0
        while ($stack.Count -gt 0 -and $n -lt 20000) {
            $d = New-Object System.IO.DirectoryInfo($stack.Pop())
            try {
                foreach ($f in $d.EnumerateFiles()) { $total += $f.Length; $n++ }
                foreach ($s in $d.EnumerateDirectories()) { if (-not ($s.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $stack.Push($s.FullName) } }
            } catch { }
        }
    } catch { }
    return $total
}

function Remove-AstraLeftovers {
    param([Parameter(Mandatory)]$Items)
    $backup = Join-Path (Get-AstraDataPath) ("backup\" + (Get-Date).ToString('yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Force -Path $backup | Out-Null
    $ok = 0; $fail = 0; $i = 0
    foreach ($it in $Items) {
        $i++
        try {
            if ($it.Type -eq 'reg') {
                $file = Join-Path $backup ("chave-$i.reg")
                & reg.exe export $it.Path $file /y 2>&1 | Out-Null
                $r = Get-AstraRegBase $it.Path
                try { $r.Base.DeleteSubKeyTree($r.SubKey, $false) } finally { $r.Base.Close() }
                Write-AstraLog "  Chave removida (cópia em $file): $($it.Path)"
            } else {
                Remove-AstraToRecycle -Path $it.Path
                Write-AstraLog "  Enviado para a Lixeira: $($it.Path)"
            }
            $ok++
        } catch { $fail++; Write-AstraLog "  $($it.Path): $($_.Exception.Message)" 'AVISO' }
    }
    Write-AstraLog "Restos removidos: $ok. Com problema: $fail. Backup do registro em $backup" 'OK'
    return @{ Ok = $ok; Fail = $fail; Backup = $backup }
}

# ---------- Componentes (runtimes) ----------
function Get-AstraRuntimeCatalog {
    # Match = trecho do nome no "Programas e Recursos" que indica que já está instalado
    return @(
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Name = 'Visual C++ 2015-2022 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2015-20\d\d .*\(x64\)|Visual C\+\+ 2015-20\d\d .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2015+.x86'; Name = 'Visual C++ 2015-2022 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2015-20\d\d .*\(x86\)|Visual C\+\+ 2015-20\d\d .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2013.x64'; Name = 'Visual C++ 2013 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2013 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2013.x86'; Name = 'Visual C++ 2013 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2013 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2012.x64'; Name = 'Visual C++ 2012 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2012 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2012.x86'; Name = 'Visual C++ 2012 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2012 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2010.x64'; Name = 'Visual C++ 2010 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2010 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2010.x86'; Name = 'Visual C++ 2010 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2010 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2008.x64'; Name = 'Visual C++ 2008 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2008 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2008.x86'; Name = 'Visual C++ 2008 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2008 Redistributable(?!.*x64)'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2005.x64'; Name = 'Visual C++ 2005 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2005 .*x64'; Rec = $false }
        @{ Id = 'Microsoft.VCRedist.2005.x86'; Name = 'Visual C++ 2005 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2005 Redistributable(?!.*x64)'; Rec = $false }
        @{ Id = 'Microsoft.DirectX'; Name = 'DirectX End-User Runtime (DirectX 9/10/11 antigos)'; Group = 'Jogos'; Match = '__dx'; Rec = $true }
        @{ Id = 'Microsoft.XNARedist'; Name = 'XNA Framework 4.0'; Group = 'Jogos'; Match = 'XNA Framework Redistributable'; Rec = $false }
        @{ Id = 'Nvidia.PhysX'; Name = 'NVIDIA PhysX'; Group = 'Jogos'; Match = 'PhysX'; Rec = $false }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.8'; Name = '.NET Desktop Runtime 8'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 8\.'; Rec = $true }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.9'; Name = '.NET Desktop Runtime 9'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 9\.'; Rec = $false }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.6'; Name = '.NET Desktop Runtime 6'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 6\.'; Rec = $false }
        @{ Id = 'Microsoft.EdgeWebView2Runtime'; Name = 'WebView2 Runtime'; Group = '.NET e outros'; Match = 'WebView2 Runtime'; Rec = $true }
        @{ Id = 'Oracle.JavaRuntimeEnvironment'; Name = 'Java 8 (JRE)'; Group = '.NET e outros'; Match = '^Java( 8)? Update|^Java 8'; Rec = $false }
    )
}

function Get-AstraRuntimeStatus {
    Write-AstraLog 'Componentes: verificando o que já está instalado...'
    $names = @(Get-AstraInstalledPrograms | ForEach-Object { $_.Name })
    # Visual C++ e .NET costumam ser SystemComponent, então lemos também os ocultos
    foreach ($root in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
        $r = Get-AstraRegBase $root
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) { try { foreach ($sub in $key.GetSubKeyNames()) { $k = $key.OpenSubKey($sub, $false); if ($k) { try { $n = [string]$k.GetValue('DisplayName'); if ($n) { $names += $n } } finally { $k.Close() } } } } finally { $key.Close() } }
        } finally { $r.Base.Close() }
    }
    $dx = (Test-Path -LiteralPath "$env:SystemRoot\System32\d3dx9_43.dll") -and (Test-Path -LiteralPath "$env:SystemRoot\SysWOW64\d3dx9_43.dll")
    $list = @()
    foreach ($c in (Get-AstraRuntimeCatalog)) {
        $has = if ($c.Match -eq '__dx') { $dx } else { @($names | Where-Object { $_ -match $c.Match }).Count -gt 0 }
        $x = $c.Clone(); $x.Installed = [bool]$has
        $list += $x
    }
    return $list
}

# ---------- Drivers ----------
function Get-AstraDriverLink {
    param([string]$Maker, [string]$Name)
    $t = "$Maker $Name"
    if ($t -match 'NVIDIA') { return 'https://www.nvidia.com/pt-br/drivers/' }
    if ($t -match 'AMD|Radeon|Advanced Micro') { return 'https://www.amd.com/pt/support/download/drivers.html' }
    if ($t -match 'Intel') { return 'https://www.intel.com.br/content/www/br/pt/support/detect.html' }
    if ($t -match 'Realtek') { return 'https://www.realtek.com/Download/Overview' }
    return ('https://www.google.com/search?q=' + [uri]::EscapeDataString("$Name driver download"))
}

function Get-AstraDriverReport {
    Write-AstraLog 'Drivers: lendo dispositivos e versões...'
    $codes = @{ 1 = 'configurado de forma errada'; 3 = 'driver corrompido'; 10 = 'não consegue iniciar'; 18 = 'precisa reinstalar o driver'; 22 = 'desativado'; 24 = 'não está presente ou com defeito'; 28 = 'sem driver instalado'; 31 = 'driver não carregou'; 43 = 'o Windows parou o dispositivo por erro'; 45 = 'desconectado' }
    $problems = @()
    foreach ($d in @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -notin 22, 45 })) {
        $why = if ($codes.ContainsKey([int]$d.ConfigManagerErrorCode)) { $codes[[int]$d.ConfigManagerErrorCode] } else { "erro $($d.ConfigManagerErrorCode)" }
        $problems += @{ Name = $(if ($d.Name) { $d.Name } else { $d.DeviceID }); Why = $why; Code = [int]$d.ConfigManagerErrorCode; Link = (Get-AstraDriverLink $d.Manufacturer $d.Name) }
    }
    $classes = @{ DISPLAY = 'Placa de vídeo'; NET = 'Rede'; MEDIA = 'Áudio'; SYSTEM = 'Chipset'; HDC = 'Armazenamento'; SCSIADAPTER = 'Armazenamento'; BLUETOOTH = 'Bluetooth' }
    $main = @()
    foreach ($d in @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue | Where-Object { $_.DeviceClass -and $classes.ContainsKey($_.DeviceClass.ToUpper()) -and $_.DriverProviderName -and $_.DriverProviderName -notmatch '^Microsoft' -and $_.DeviceName })) {
        if ($d.DeviceClass -eq 'SYSTEM' -and $d.DeviceName -notmatch 'AMD|Intel|Chipset|SMBus|PSP|GPIO|Management Engine|Serial IO') { continue }
        if ($d.DeviceClass -eq 'NET' -and ($d.DeviceName -match 'WAN Miniport|Virtual|VPN|TAP|Loopback|Kernel Debug|Tunnel|WireGuard|Wintun|Hyper-V' -or $d.DriverProviderName -match 'WireGuard|Mullvad|OpenVPN|Tailscale')) { continue }
        $date = $null
        try { if ($d.DriverDate) { $date = [datetime]$d.DriverDate } } catch { }
        $age = if ($date) { [int]((Get-Date) - $date).TotalDays } else { -1 }
        $main += @{ Kind = $d.DeviceClass.ToUpper(); Class = $classes[$d.DeviceClass.ToUpper()]; Name = $d.DeviceName; Provider = $d.DriverProviderName; Version = $d.DriverVersion; Date = $(if ($date) { $date.ToString('dd/MM/yyyy') } else { '' }); Age = $age; Link = (Get-AstraDriverLink $d.Manufacturer $d.DeviceName) }
    }
    $seen = @{}
    $main = @($main | Sort-Object { $_.Class }, { $_.Name } | Where-Object { $k = "$($_.Name)|$($_.Version)"; if ($seen.ContainsKey($k)) { $false } else { $seen[$k] = $true; $true } })
    $bb = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $board = if ($bb) { "$($bb.Manufacturer) $($bb.Product)".Trim() } else { '' }
    $wu = Get-AstraServiceStartup -Name 'wuauserv'
    Write-AstraLog "Drivers: $($main.Count) principais, $($problems.Count) com problema." 'OK'
    return @{ Problems = @($problems); Main = @($main); Board = $board; BoardLink = $(if ($board) { 'https://www.google.com/search?q=' + [uri]::EscapeDataString("$board drivers download") } else { '' }); WuOff = ($wu -eq 'Disabled') }
}
# ===== src\core\Bench.ps1 =====
# Astra Cleaner Optimizations - teste de desempenho (antes e depois) e temperaturas

function Get-AstraBenchPath { return (Join-Path (Get-AstraDataPath) 'bench.json') }

function Get-AstraBenchHistory {
    $p = Get-AstraBenchPath
    try {
        if (Test-Path -LiteralPath $p) {
            $o = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            return @($o | ForEach-Object { $_ })
        }
    } catch { }
    return @()
}

function Initialize-AstraBenchNative {
    if ('AstraBench' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Diagnostics;
public static class AstraBench {
    // Trabalho fixo de CPU em 1 núcleo: quanto menor o tempo, melhor
    public static double CpuMs() {
        var sw = Stopwatch.StartNew();
        double acc = 0;
        for (int r = 0; r < 3; r++) {
            for (int i = 1; i < 12000000; i++) { acc += Math.Sqrt(i) * (i % 7) / (i % 13 + 1); }
        }
        sw.Stop();
        if (acc == 42) Console.Write("");
        return sw.Elapsed.TotalMilliseconds;
    }
}
'@
}

function Invoke-AstraBenchmark {
    param([string]$Label = '')
    $m = [ordered]@{}
    Write-AstraLog 'Teste: medindo processador (1 núcleo)...'
    try { Initialize-AstraBenchNative; [void][AstraBench]::CpuMs(); $m['cpu'] = [math]::Round(([AstraBench]::CpuMs() + [AstraBench]::CpuMs()) / 2) } catch { $m['cpu'] = $null }

    Write-AstraLog 'Teste: medindo tempo para abrir programas...'
    $times = @()
    for ($i = 0; $i -lt 6; $i++) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $p = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" -ArgumentList '/c exit' -WindowStyle Hidden -PassThru
        $p.WaitForExit()
        $sw.Stop()
        $times += $sw.Elapsed.TotalMilliseconds
    }
    $m['launch'] = [math]::Round((($times | Sort-Object | Select-Object -Skip 1 -First 4) | Measure-Object -Average).Average, 1)

    Write-AstraLog 'Teste: medindo velocidade de gravação do disco...'
    try {
        $file = Join-Path $env:TEMP 'astra-bench.tmp'
        $buf = New-Object byte[] (4MB)
        (New-Object Random).NextBytes($buf)
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $fs = New-Object IO.FileStream($file, [IO.FileMode]::Create, [IO.FileAccess]::Write, [IO.FileShare]::None, [int]4MB, [IO.FileOptions]::WriteThrough)
        try { for ($i = 0; $i -lt 64; $i++) { $fs.Write($buf, 0, $buf.Length) }; $fs.Flush($true) } finally { $fs.Close() }
        $sw.Stop()
        $m['disk'] = [math]::Round(256 / $sw.Elapsed.TotalSeconds)
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    } catch { $m['disk'] = $null }

    Write-AstraLog 'Teste: medindo latência de rede...'
    try {
        $png = New-Object Net.NetworkInformation.Ping
        $vals = @()
        for ($i = 0; $i -lt 6; $i++) { $r = $png.Send('1.1.1.1', 1500); if ($r.Status -eq 'Success') { $vals += $r.RoundtripTime } }
        $m['ping'] = if ($vals) { [math]::Round(($vals | Measure-Object -Average).Average, 1) } else { $null }
    } catch { $m['ping'] = $null }

    Write-AstraLog 'Teste: lendo memória, processos e serviços...'
    $os = Get-CimInstance Win32_OperatingSystem
    $m['ram'] = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 2)
    $m['procs'] = @(Get-Process).Count
    $m['services'] = @(Get-Service | Where-Object { $_.Status -eq 'Running' }).Count
    try {
        $ev = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction Stop
        $d = Get-AstraEventData $ev
        $m['boot'] = [math]::Round([double]$d['BootTime'] / 1000, 1)
    } catch { $m['boot'] = $null }

    $hist = @(Get-AstraBenchHistory)
    if (-not $Label) { $Label = if ($hist.Count -eq 0) { 'Antes' } else { 'Depois' } }
    $entry = [pscustomobject]@{ time = (Get-Date).ToString('s'); label = $Label; m = [pscustomobject]$m }
    $hist = @($hist) + $entry
    if ($hist.Count -gt 20) { $hist = $hist[($hist.Count - 20)..($hist.Count - 1)] }
    ConvertTo-Json -InputObject @($hist) -Depth 5 | Set-Content -LiteralPath (Get-AstraBenchPath) -Encoding UTF8
    Write-AstraLog 'Teste de desempenho concluído.' 'OK'
    return @{ History = @($hist) }
}

function Clear-AstraBenchHistory {
    Remove-Item -LiteralPath (Get-AstraBenchPath) -Force -ErrorAction SilentlyContinue
}

function Get-AstraBenchMetrics {
    # Key, rótulo, unidade, menor é melhor?
    return @(
        @{ Key = 'boot'; Label = 'Tempo de boot (último)'; Unit = 's'; Lower = $true }
        @{ Key = 'launch'; Label = 'Tempo para abrir um programa'; Unit = 'ms'; Lower = $true }
        @{ Key = 'cpu'; Label = 'Teste de CPU (1 núcleo)'; Unit = 'ms'; Lower = $true }
        @{ Key = 'disk'; Label = 'Gravação no disco'; Unit = 'MB/s'; Lower = $false }
        @{ Key = 'ping'; Label = 'Ping (1.1.1.1)'; Unit = 'ms'; Lower = $true }
        @{ Key = 'ram'; Label = 'RAM em uso'; Unit = 'GB'; Lower = $true }
        @{ Key = 'procs'; Label = 'Processos abertos'; Unit = ''; Lower = $true }
        @{ Key = 'services'; Label = 'Serviços rodando'; Unit = ''; Lower = $true }
    )
}

# ---------- Temperaturas (runspace próprio, leve) ----------
$Script:AstraTempScript = @'
param($Sync)
$smi = @("$env:SystemRoot\System32\nvidia-smi.exe", "$env:ProgramFiles\NVIDIA Corporation\NVSMI\nvidia-smi.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$acpiOk = $true
while (-not $Sync.Stop) {
    $cpu = $null
    if ($acpiOk) {
        try {
            $z = @(Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop)
            $vals = @($z | ForEach-Object { [double]$_.CurrentTemperature / 10 - 273.15 } | Where-Object { $_ -gt 5 -and $_ -lt 125 })
            if ($vals) { $cpu = [math]::Round(($vals | Measure-Object -Maximum).Maximum) } else { $acpiOk = $false }
        } catch { $acpiOk = $false }
    }
    $gpu = $null; $gpuLoad = $null
    if ($smi) {
        try {
            $o = (& $smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
            if ($o) { $p = $o -split ','; $gpu = [int]$p[0].Trim(); $gpuLoad = [int]$p[1].Trim() }
        } catch { }
    }
    $Sync.Temps = @{ Cpu = $cpu; Gpu = $gpu; GpuLoad = $gpuLoad; HasSmi = [bool]$smi; At = [DateTime]::Now }
    for ($i = 0; $i -lt 20 -and -not $Sync.Stop; $i++) { Start-Sleep -Milliseconds 100 }
}
'@

function Start-AstraTempMonitor {
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraTempScript).AddArgument($Script:Sync)
        $Script:TempMon = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Monitor de temperatura indisponível: $($_.Exception.Message)" 'AVISO' }
}

function Stop-AstraTempMonitor {
    $Script:Sync.Stop = $true
    if ($Script:TempMon) {
        try { [void]$Script:TempMon.Handle.AsyncWaitHandle.WaitOne(2500); $Script:TempMon.PS.Dispose(); $Script:TempMon.RS.Dispose() } catch { }
    }
}
# ===== src\core\Downloads.ps1 =====
# Astra Cleaner Optimizations - central de downloads (drivers, componentes, jogos, programas)
# Tudo vem da fonte oficial: pelo winget (instalador conferido pelo hash SHA-256 do manifesto da Microsoft)
# ou por download direto do fabricante, com a assinatura digital conferida antes de abrir.

function Get-AstraHardwareTags {
    $tags = @{}
    try {
        foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction Stop)) {
            $n = "$($g.Name) $($g.AdapterCompatibility)"
            if ($n -match 'NVIDIA') { $tags['gpu-nvidia'] = $true }
            if ($n -match 'AMD|Radeon|Advanced Micro') { $tags['gpu-amd'] = $true }
            if ($n -match 'Intel') { $tags['gpu-intel'] = $true }
        }
    } catch { }
    try {
        $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
        if ($cpu.Manufacturer -match 'AMD' -or $cpu.Name -match 'AMD|Ryzen') { $tags['cpu-amd'] = $true }
        if ($cpu.Manufacturer -match 'Intel' -or $cpu.Name -match 'Intel') { $tags['cpu-intel'] = $true }
    } catch { }
    return $tags
}

# Catálogo unificado. Method: winget | url | amdchipset | link
function Get-AstraDownloadCatalog {
    param($Tags = @{})
    $list = New-Object System.Collections.Generic.List[object]
    $add = { param($h) $list.Add($h) }
    # ---- Drivers (só aparece o que combina com o seu hardware) ----
    if ($Tags['gpu-nvidia']) {
        & $add @{ Key = 'nvclean'; Name = 'NVCleanstall (driver NVIDIA limpo)'; Cat = 'Drivers'; Group = 'Placa de vídeo NVIDIA'; Method = 'winget'; Winget = 'TechPowerUp.NVCleanstall'; Match = 'NVCleanstall'; Rec = $true; Open = 'NVCleanstall.exe'
            Desc = 'Baixa o driver oficial da NVIDIA e deixa você instalar só o necessário: sem telemetria e sem GeForce Experience. O Astra instala e abre ele para você.' }
    }
    if ($Tags['gpu-amd']) {
        & $add @{ Key = 'amdgpu'; Name = 'AMD Software: Adrenalin (driver Radeon)'; Cat = 'Drivers'; Group = 'Placa de vídeo AMD'; Method = 'link'; Url = 'https://www.amd.com/pt/support/download/drivers.html'; Match = 'AMD Software'; Rec = $true
            Desc = 'A AMD só publica o instalador automático no site dela: o botão abre a página oficial.' }
    }
    if ($Tags['gpu-nvidia'] -or $Tags['gpu-amd']) {
        & $add @{ Key = 'ddu'; Name = 'DDU (remover driver de vídeo por completo)'; Cat = 'Drivers'; Group = 'Placa de vídeo'; Method = 'winget'; Winget = 'Wagnardsoft.DisplayDriverUninstaller'; Match = 'Display Driver Uninstaller'; Rec = $false
            Desc = 'Útil só para trocar de placa ou resolver um driver corrompido. Use no Modo de Segurança.' }
    }
    if ($Tags['cpu-amd']) {
        & $add @{ Key = 'amdchipset'; Name = 'AMD Chipset Software (Ryzen)'; Cat = 'Drivers'; Group = 'Chipset'; Method = 'amdchipset'; Match = 'AMD Chipset Software'; Rec = $true; Signer = 'Advanced Micro Devices'
            Desc = 'Pacote oficial da AMD com os drivers do chipset e o plano de energia Ryzen. Baixado direto de drivers.amd.com, com a assinatura da AMD conferida.' }
    }
    if ($Tags['cpu-intel'] -or $Tags['gpu-intel']) {
        & $add @{ Key = 'inteldsa'; Name = 'Intel Driver & Support Assistant'; Cat = 'Drivers'; Group = 'Chipset'; Method = 'winget'; Winget = 'Intel.IntelDriverAndSupportAssistant'; Match = 'Intel.*Driver.*Support Assistant'; Rec = $true
            Desc = 'Ferramenta oficial da Intel que encontra e instala o chipset, o vídeo integrado, o Wi-Fi e o Bluetooth certos para o seu PC.' }
    }
    # ---- Componentes ----
    $urls = @{
        'Microsoft.VCRedist.2015+.x64' = @('https://aka.ms/vs/17/release/vc_redist.x64.exe', '/install /quiet /norestart')
        'Microsoft.VCRedist.2015+.x86' = @('https://aka.ms/vs/17/release/vc_redist.x86.exe', '/install /quiet /norestart')
        'Microsoft.DirectX' = @('https://download.microsoft.com/download/1/7/1/1718CCC4-6315-4D8E-9543-8E28A4E18C4C/dxwebsetup.exe', '/Q')
    }
    foreach ($c in (Get-AstraRuntimeCatalog)) {
        $h = @{ Key = $c.Id; Name = $c.Name; Cat = 'Componentes'; Group = $c.Group; Method = 'winget'; Winget = $c.Id; Match = $c.Match; Rec = [bool]$c.Rec; Desc = '' }
        if ($urls.ContainsKey($c.Id)) { $h.Url = $urls[$c.Id][0]; $h.Args = $urls[$c.Id][1]; $h.Signer = 'Microsoft' }
        if ($c.Id -eq 'Microsoft.DirectX') { $h.Desc = 'Arquivos antigos do DirectX 9/10/11 (d3dx9_43.dll, xinput1_3.dll...) que muitos jogos ainda pedem. O DirectX 12 já vem no Windows.' }
        & $add $h
    }
    & $add @{ Key = 'Microsoft.EdgeWebView2Runtime'; Name = 'Microsoft Edge WebView2 Runtime'; Cat = 'Componentes'; Group = 'Windows'; Method = 'winget'; Winget = 'Microsoft.EdgeWebView2Runtime'; Match = 'Microsoft Edge WebView2'; Rec = $false
        Url = 'https://go.microsoft.com/fwlink/p/?LinkId=2124703'; Args = '/silent /install'; Signer = 'Microsoft'
        Desc = 'Motor que Discord, Steam, Office, Widgets e vários apps usam para mostrar telas. Instale se removeu junto com o Edge e algum programa parou de abrir.' }
    & $add @{ Key = 'Microsoft.Edge'; Name = 'Microsoft Edge (navegador)'; Cat = 'Programas'; Group = 'Navegadores'; Method = 'winget'; Winget = 'Microsoft.Edge'; Match = '^Microsoft Edge$'; Rec = $false
        Desc = 'Reinstala o Edge. Se você removeu ele pelo Astra, o bloqueio de reinstalação é tirado automaticamente.' }
    # ---- Jogos, programas e ferramentas (catálogo do winget) ----
    foreach ($p in (Get-AstraWingetCatalog)) {
        if ($p.Group -eq 'Componentes') { continue }
        $cat = switch ($p.Group) { 'Jogos' { 'Jogos' } 'Hardware' { 'Ferramentas' } default { 'Programas' } }
        $grp = if ($cat -eq 'Jogos') { 'Lojas e launchers' } else { $p.Group }
        & $add @{ Key = $p.Id; Name = $p.Name; Cat = $cat; Group = $grp; Method = 'winget'; Winget = $p.Id; Match = ''; Rec = $false; Desc = '' }
    }
    foreach ($x in @(
            @{ Key = 'GOG.Galaxy'; Name = 'GOG Galaxy'; Group = 'Lojas e launchers' }
            @{ Key = 'Blizzard.BattleNet'; Name = 'Battle.net'; Group = 'Lojas e launchers' }
            @{ Key = 'Playnite.Playnite'; Name = 'Playnite (biblioteca única de jogos)'; Group = 'Utilitários para jogos' }
            @{ Key = 'CPUID.HWMonitor'; Name = 'HWMonitor'; Group = 'Hardware'; Cat = 'Ferramentas' }
            @{ Key = 'CrystalDewWorld.CrystalDiskMark'; Name = 'CrystalDiskMark'; Group = 'Hardware'; Cat = 'Ferramentas' }
            @{ Key = 'Microsoft.Sysinternals.Autoruns'; Name = 'Autoruns (Sysinternals)'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'Microsoft.Sysinternals.ProcessExplorer'; Name = 'Process Explorer (Sysinternals)'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'BleachBit.BleachBit'; Name = 'BleachBit'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'Resplendence.LatencyMon'; Name = 'LatencyMon (teste de latência de drivers)'; Group = 'Sistema'; Cat = 'Ferramentas' }
        )) {
        $cat = if ($x.Cat) { $x.Cat } else { 'Jogos' }
        & $add @{ Key = $x.Key; Name = $x.Name; Cat = $cat; Group = $x.Group; Method = 'winget'; Winget = $x.Key; Match = ''; Rec = $false; Desc = '' }
    }
    return $list.ToArray()
}

# Nomes e versões de tudo que está em "Programas e Recursos" (inclui componentes ocultos)
function Get-AstraUninstallNames {
    $map = @{}
    $roots = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    foreach ($root in $roots) {
        $r = Get-AstraRegBase $root
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try {
                    foreach ($sub in $key.GetSubKeyNames()) {
                        $k = $key.OpenSubKey($sub, $false)
                        if (-not $k) { continue }
                        try { $n = [string]$k.GetValue('DisplayName'); if ($n) { $map[$n] = [string]$k.GetValue('DisplayVersion') } } finally { $k.Close() }
                    }
                } finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }
    return $map
}

# Procura a versão mais nova do AMD Chipset Software no site oficial
function Get-AstraAmdChipsetLatest {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $pages = 'https://www.amd.com/en/support/downloads/drivers.html/chipsets/am4/b550.html', 'https://www.amd.com/en/support/downloads/drivers.html/chipsets/am5/x670.html'
    $best = $null
    foreach ($p in $pages) {
        try {
            $wc = New-Object Net.WebClient
            $wc.Headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
            $html = $wc.DownloadString($p)
            $wc.Dispose()
            foreach ($m in [regex]::Matches($html, 'https://drivers\.amd\.com/drivers/amd_chipset_software_(\d+(?:\.\d+){2,3})\.exe')) {
                $v = [version]$m.Groups[1].Value
                if (-not $best -or $v -gt $best.V) { $best = @{ V = $v; Version = $m.Groups[1].Value; Url = $m.Value } }
            }
            if ($best) { break }
        } catch { Write-AstraLog "Site da AMD: $($_.Exception.Message)" 'AVISO' }
    }
    return $best
}

function Compare-AstraVersion {
    param([string]$Installed, [string]$Latest)
    try {
        $a = [version](($Installed -replace '[^\d\.]', '') -replace '^(\d+\.\d+\.\d+\.\d+).*', '$1')
        $b = [version](($Latest -replace '[^\d\.]', '') -replace '^(\d+\.\d+\.\d+\.\d+).*', '$1')
        return $a.CompareTo($b)
    } catch { return 0 }
}

# Status: installed | outdated | missing
function Get-AstraDownloadStatus {
    Write-AstraLog 'Downloads: verificando o que já está instalado...'
    $tags = Get-AstraHardwareTags
    $cat = @(Get-AstraDownloadCatalog -Tags $tags)
    $names = Get-AstraUninstallNames
    $dx = (Test-Path -LiteralPath "$env:SystemRoot\System32\d3dx9_43.dll") -and (Test-Path -LiteralPath "$env:SystemRoot\SysWOW64\d3dx9_43.dll")
    # winget list mostra o que está instalado (pelo Id) e se há versão nova
    $wl = @{}
    $wingetOk = (Test-AstraWinget).State -eq 'ok'
    if ($wingetOk) {
        Write-AstraLog 'Downloads: comparando versões pelo winget (pode levar alguns segundos)...'
        try {
            $r = Invoke-AstraWinget @('list', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity')
            foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
                if ($c.Count -lt 3 -or -not $c[1] -or $c[1] -match '\s') { continue }
                $avail = if ($c.Count -ge 5) { $c[3] } else { '' }
                if ($avail -eq 'winget') { $avail = '' }
                $wl[$c[1]] = @{ Version = $c[2]; Available = $avail }
            }
        } catch { Write-AstraLog "winget list: $($_.Exception.Message)" 'AVISO' }
    }
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($it in $cat) {
        $x = $it.Clone()
        $x.Status = 'missing'; $x.Version = ''; $x.Latest = ''
        if ($x.Winget -and $wl.ContainsKey($x.Winget)) {
            $x.Status = 'installed'; $x.Version = $wl[$x.Winget].Version
            if ($wl[$x.Winget].Available) { $x.Status = 'outdated'; $x.Latest = $wl[$x.Winget].Available }
        }
        if ($x.Status -eq 'missing') {
            if ($x.Match -eq '__dx') { if ($dx) { $x.Status = 'installed' } }
            elseif ($x.Match) {
                foreach ($n in $names.Keys) { if ($n -match $x.Match) { $x.Status = 'installed'; $x.Version = $names[$n]; break } }
            }
        }
        if ($x.Method -eq 'amdchipset') {
            $latest = Get-AstraAmdChipsetLatest
            if ($latest) {
                $x.Latest = $latest.Version; $x.Url = $latest.Url
                if ($x.Status -eq 'installed' -and $x.Version -and (Compare-AstraVersion $x.Version $latest.Version) -lt 0) { $x.Status = 'outdated' }
            }
        }
        $out.Add($x)
    }
    $miss = @($out | Where-Object { $_.Rec -and $_.Status -eq 'missing' }).Count
    $old = @($out | Where-Object { $_.Status -eq 'outdated' }).Count
    Write-AstraLog "Downloads: $miss recomendado(s) faltando, $old com versão nova." 'OK'
    return @{ Items = $out.ToArray(); Winget = $wingetOk; Tags = $tags }
}

# ---------- Assinatura digital ----------
function Test-AstraSignature {
    param([string]$Path, [string]$Signer)
    $s = Get-AuthenticodeSignature -LiteralPath $Path
    $cn = ''
    if ($s.SignerCertificate) { $cn = ($s.SignerCertificate.Subject -split ',')[0] -replace '^CN=', '' -replace '"', '' }
    $ok = ($s.Status -eq 'Valid') -and (-not $Signer -or $s.SignerCertificate.Subject -match $Signer)
    return @{ Ok = $ok; Status = [string]$s.Status; Signer = $cn }
}

# ---------- Fila de downloads (runspace próprio, roda em paralelo com o resto do app) ----------
$Script:AstraDlWorker = @'
$wingetExe = $null
function Set-DlState { param($It, [string]$State, [string]$Msg) $It.State = $State; if ($null -ne $Msg) { $It.Msg = $Msg }; $AstraSync.DlRev++ }
function Stop-DlTree { param([int]$ProcId) try { & taskkill.exe /T /F /PID $ProcId 2>&1 | Out-Null } catch { } }
function Get-DlBytes { param([string]$N, [string]$U) $v = [double]($N -replace ',', '.'); switch ($U) { 'KB' { $v * 1KB } 'MB' { $v * 1MB } 'GB' { $v * 1GB } default { $v } } }
function Update-DlSpeed {
    param($It, [double]$Done)
    $now = [DateTime]::UtcNow
    if (-not $It.T0) { $It.T0 = $now; $It.B0 = $Done; return }
    $dt = ($now - $It.T0).TotalSeconds
    if ($dt -ge 0.7) {
        $inst = ($Done - $It.B0) / $dt
        $It.Speed = if ($It.Speed) { 0.6 * $It.Speed + 0.4 * $inst } else { $inst }
        $It.T0 = $now; $It.B0 = $Done
        if ($It.Speed -gt 1 -and $It.Total -gt 0) { $It.Eta = [int](($It.Total - $Done) / $It.Speed) } else { $It.Eta = -1 }
    }
    $It.Done = $Done
    $AstraSync.DlRev++
}

function Invoke-DlWinget {
    param($It)
    if (-not $wingetExe) {
        $t = Test-AstraWinget
        if ($t.State -ne 'ok') { throw 'O winget não está funcionando. Abra Programas e use Instalar winget.' }
        $script:wingetExe = $t.Path
    }
    $verb = if ($It.Upgrade) { 'upgrade' } else { 'install' }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $wingetExe
    $psi.Arguments = "$verb --id `"$($It.Winget)`" -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity"
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $p = [Diagnostics.Process]::Start($psi)
    $It.Pid = $p.Id
    $sr = $p.StandardOutput
    $last = ''
    while ($true) {
        $task = $sr.ReadLineAsync()
        while (-not $task.Wait(250)) {
            if ($It.Cancel) { Stop-DlTree $p.Id; throw 'cancelado' }
        }
        $line = $task.Result
        if ($null -eq $line) { break }
        if ($It.Cancel) { Stop-DlTree $p.Id; throw 'cancelado' }
        $l = $line.Trim()
        if (-not $l) { continue }
        $m = [regex]::Match($l, '([\d\.,]+)\s*(KB|MB|GB)\s*/\s*([\d\.,]+)\s*(KB|MB|GB)')
        if ($m.Success) {
            if ($It.State -ne 'baixando') { Set-DlState $It 'baixando' 'Baixando pelo winget...' }
            $It.Total = Get-DlBytes $m.Groups[3].Value $m.Groups[4].Value
            Update-DlSpeed $It (Get-DlBytes $m.Groups[1].Value $m.Groups[2].Value)
            continue
        }
        if ($l -match '^[\s\-\\|/█▒]+$' -or $l -match '^\d+%$') { continue }
        if ($l -match 'hash.*(verified|verificad|conferid)|(verified|verificad).*hash') { $It.Sig = 'Hash SHA-256 conferido pelo winget'; $AstraSync.DlRev++ }
        if ($l -match 'Starting package install|Iniciando.*instala|Installing|Instalando') { $It.Done = $It.Total; Set-DlState $It 'instalando' 'Instalando em modo silencioso...' }
        $last = $l
    }
    $p.WaitForExit()
    $code = $p.ExitCode
    if ($code -ne 0) {
        # -1978335189 = nenhuma atualização aplicável / já instalado
        if ($code -eq -1978335189 -or $code -eq -1978335135) { return 'Já estava na versão mais nova.' }
        throw "$last (código $code)"
    }
    return 'Instalado.'
}

function Invoke-DlUrl {
    param($It)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    # Pasta protegida: só administradores escrevem, então o arquivo conferido é o mesmo que roda
    $dir = Get-AstraSecureDir -Name ('dl-' + ($It.Key -replace '[^\w\.-]', '_'))
    $url = $It.Url
    if ($It.Method -eq 'amdchipset' -and -not $url) {
        Set-DlState $It 'baixando' 'Procurando a versão mais nova no site da AMD...'
        $l = Get-AstraAmdChipsetLatest
        if (-not $l) { throw 'Não consegui ler o site da AMD agora. Tente de novo mais tarde.' }
        $url = $l.Url
    }
    $name = [IO.Path]::GetFileName(([uri]$url).AbsolutePath)
    if (-not $name -or $name -notmatch '\.(exe|msi)$') { $name = ($It.Key -replace '[^\w\.-]', '_') + '.exe' }
    $file = Join-Path $dir $name
    $req = [Net.HttpWebRequest]::Create($url)
    $req.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
    if ($url -match 'amd\.com') { $req.Referer = 'https://www.amd.com/' }
    $req.AllowAutoRedirect = $true
    $req.Timeout = 30000
    $resp = $req.GetResponse()
    $It.Total = [double]$resp.ContentLength
    Set-DlState $It 'baixando' 'Baixando direto do fabricante...'
    $in = $resp.GetResponseStream()
    $fs = [IO.File]::Create($file)
    $buf = New-Object byte[] 65536
    $done = 0.0
    try {
        while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
            if ($It.Cancel) { throw 'cancelado' }
            $fs.Write($buf, 0, $n)
            $done += $n
            Update-DlSpeed $It $done
        }
    } catch {
        $fs.Close(); $in.Close(); $resp.Close()
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
        throw
    }
    $fs.Close(); $in.Close(); $resp.Close()
    $It.Done = $done
    Set-DlState $It 'verificando' 'Conferindo a assinatura digital...'
    $sig = Test-AstraSignature -Path $file -Signer $It.Signer
    if (-not $sig.Ok) {
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
        $who = if ($sig.Signer) { "assinado por $($sig.Signer)" } else { 'sem assinatura' }
        throw "Assinatura digital não confere ($who, estado $($sig.Status)). Por segurança o Astra NÃO abriu o arquivo e apagou o download."
    }
    $It.Sig = "Assinatura digital válida: $($sig.Signer)"
    Write-AstraLog "  $($It.Name): assinatura válida de $($sig.Signer)." 'OK'
    Set-DlState $It 'instalando' $(if ($It.Args) { 'Instalando em modo silencioso...' } else { 'O instalador abriu: siga os passos dele.' })
    $sp = @{ FilePath = $file; PassThru = $true; Wait = $true }
    if ($It.Args) { $sp.ArgumentList = $It.Args }
    $p = Start-Process @sp
    $code = $p.ExitCode
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    if ($code -ne 0 -and $code -ne 3010 -and $code -ne 1641) { throw "O instalador terminou com código $code." }
    if ($code -eq 3010 -or $code -eq 1641) { return 'Instalado. Reinicie o PC para concluir.' }
    return 'Instalado.'
}

function Open-DlTool {
    param([string]$Exe)
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $f = Get-ChildItem -LiteralPath $root -Filter $Exe -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return $true }
    }
    return $false
}

while (-not $AstraSync.Stop) {
    $it = $null
    if (-not $AstraSync.DlQueue.TryDequeue([ref]$it)) { Start-Sleep -Milliseconds 250; continue }
    if ($it.Cancel) { Set-DlState $it 'cancelado' 'Cancelado.'; continue }
    $it.Started = [DateTime]::Now
    Write-AstraLog "Download: $($it.Name)..."
    try {
        $useUrl = $true
        if ($it.Method -eq 'winget') { $useUrl = [bool]($it.Url -and (Test-AstraWinget).State -ne 'ok') }
        Set-DlState $it 'baixando' 'Começando...'
        $msg = if ($useUrl) { Invoke-DlUrl $it } else { Invoke-DlWinget $it }
        if ($it.Open) { if (Open-DlTool $it.Open) { $msg += ' Abri o programa para você.' } }
        Set-DlState $it 'ok' $msg
        Write-AstraLog "  $($it.Name): $msg" 'OK'
    } catch {
        $e = $_.Exception.Message
        if ($e -match 'cancelado' -or $it.Cancel) { Set-DlState $it 'cancelado' 'Cancelado.'; Write-AstraLog "  $($it.Name): cancelado." 'AVISO' }
        else { Set-DlState $it 'erro' $e; Write-AstraLog "  $($it.Name): $e" 'ERRO' }
    }
    $AstraSync.DlChanged = $true
}
'@

function New-AstraRunspace {
    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    foreach ($fn in (Get-ChildItem function: | Where-Object { $_.Name -match 'Astra' })) {
        $iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry -ArgumentList $fn.Name, $fn.Definition))
    }
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraSync', $Script:Sync, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraTweaks', $Script:AllTweaks, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraVersion', $AstraVersion, ''))
    $rs = [runspacefactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'
    $rs.Open()
    return $rs
}

function Start-AstraDownloadWorker {
    if ($Script:DlWorker) { return }
    try {
        $Script:Sync.DlQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
        $Script:Sync.DlItems = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
        $Script:Sync.DlRev = 0
        $Script:Sync.DlChanged = $false
        $rs = New-AstraRunspace
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraDlWorker)
        $Script:DlWorker = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Fila de downloads indisponível: $($_.Exception.Message)" 'ERRO' }
}

function Stop-AstraDownloadWorker {
    if (-not $Script:DlWorker) { return }
    foreach ($it in @($Script:Sync.DlItems)) { $it.Cancel = $true }
    try { [void]$Script:DlWorker.Handle.AsyncWaitHandle.WaitOne(3000); $Script:DlWorker.PS.Dispose(); $Script:DlWorker.RS.Dispose() } catch { }
}

# Coloca um item na fila. Devolve o item (hashtable sincronizada que a interface acompanha)
function Add-AstraDownload {
    param([hashtable]$Item, [switch]$Upgrade)
    Start-AstraDownloadWorker
    if ($Item.Key -eq 'Microsoft.Edge') { try { Set-AstraEdgeBlock $false } catch { } }
    foreach ($q in @($Script:Sync.DlItems)) {
        if ($q.Key -eq $Item.Key -and $q.State -in 'fila', 'baixando', 'verificando', 'instalando') { return $q }
    }
    $it = [hashtable]::Synchronized(@{})
    foreach ($k in $Item.Keys) { $it[$k] = $Item[$k] }
    $it.Upgrade = [bool]$Upgrade -or ($Item.Status -eq 'outdated')
    $Script:DlCounter = [int]$Script:DlCounter + 1
    $it.Qid = $Script:DlCounter
    $it.State = 'fila'; $it.Msg = 'Na fila'; $it.Done = 0.0; $it.Total = 0.0; $it.Speed = 0.0; $it.Eta = -1; $it.Cancel = $false; $it.Sig = ''
    [void]$Script:Sync.DlItems.Add($it)
    $Script:Sync.DlQueue.Enqueue($it)
    $Script:Sync.DlRev++
    return $it
}
# ===== src\core\Maint.ps1 =====
# Astra Cleaner Optimizations - Windows Update manual, discos, duplicados, rede, manutenção agendada, backup de drivers e kit

# ---------- Windows Update manual (funciona mesmo com o Windows Update desligado) ----------
function Use-AstraWuService {
    param([scriptblock]$Body)
    $prev = Get-AstraServiceStartup -Name 'wuauserv'
    $changed = $false
    try {
        if ($prev -eq 'Disabled') { Set-AstraServiceStartup -Name 'wuauserv' -Startup 'Manual'; $changed = $true; Write-AstraLog 'Windows Update: ligando o serviço só durante esta tarefa...' }
        try { Start-Service -Name wuauserv -ErrorAction Stop } catch { throw "Não consegui iniciar o serviço do Windows Update: $($_.Exception.Message)" }
        return (& $Body)
    } finally {
        if ($changed) {
            try { Set-AstraServiceStartup -Name 'wuauserv' -Startup 'Disabled'; Write-AstraLog 'Windows Update: serviço desligado de novo, como estava.' 'OK' } catch { Write-AstraLog "Windows Update: não consegui desligar o serviço de novo: $($_.Exception.Message)" 'AVISO' }
        }
    }
}

function ConvertTo-AstraWuItem {
    param($U)
    $cats = @($U.Categories | ForEach-Object { [string]$_.Name })
    $kb = @($U.KBArticleIDs | ForEach-Object { "KB$_" }) -join ', '
    $title = [string]$U.Title
    $kind = 'outro'
    if ([int]$U.Type -eq 2 -or ($cats -match '^Drivers?$')) { $kind = 'driver' }
    elseif ($title -match 'Defender|Antimalware|Security Intelligence|Intelig.ncia de Seguran') { $kind = 'defender' }
    elseif ($cats -match 'Security|Seguran|Critical|Cr.ticas' -or $title -match 'Cumulative|Cumulativa|Seguran|Security') { $kind = 'seguranca' }
    if ($title -match 'Preview|Pr.via|Visualiza') { $kind = 'previa' }
    $size = [int64]0
    try { $size = [int64]$U.MaxDownloadSize } catch { }
    return @{ Id = [string]$U.Identity.UpdateID; Title = $title; Kb = $kb; Size = $size; Kind = $kind; Severity = [string]$U.MsrcSeverity; Reboot = [bool]$U.InstallationBehavior.RebootBehavior }
}

function Get-AstraWuUpdates {
    Write-AstraLog 'Windows Update: procurando atualizações (pode levar alguns minutos)...'
    return (Use-AstraWuService {
            $s = New-Object -ComObject Microsoft.Update.Session
            $s.ClientApplicationID = 'Astra Cleaner'
            $res = $s.CreateUpdateSearcher().Search('IsInstalled=0 and IsHidden=0')
            $list = New-Object System.Collections.Generic.List[object]
            foreach ($u in $res.Updates) { $list.Add((ConvertTo-AstraWuItem $u)) }
            $order = @{ seguranca = 0; defender = 1; driver = 2; outro = 3; previa = 4 }
            Write-AstraLog "Windows Update: $($list.Count) atualização(ões) disponível(is)." 'OK'
            @{ Items = @($list.ToArray() | Sort-Object { $order[$_.Kind] }, { $_.Title }) }
        })
}

function Install-AstraWuUpdates {
    param([string[]]$Ids)
    return (Use-AstraWuService {
            $s = New-Object -ComObject Microsoft.Update.Session
            $s.ClientApplicationID = 'Astra Cleaner'
            Write-AstraLog 'Windows Update: preparando as atualizações escolhidas...'
            $res = $s.CreateUpdateSearcher().Search('IsInstalled=0 and IsHidden=0')
            $todo = @($res.Updates | Where-Object { $Ids -contains [string]$_.Identity.UpdateID })
            $ok = 0; $fail = 0; $reboot = $false; $i = 0
            foreach ($u in $todo) {
                $i++
                $title = [string]$u.Title
                try {
                    if (-not $u.EulaAccepted) { $u.AcceptEula() }
                    $col = New-Object -ComObject Microsoft.Update.UpdateColl
                    [void]$col.Add($u)
                    if (-not $u.IsDownloaded) {
                        Write-AstraLog "Baixando ($i de $($todo.Count)): $title"
                        $d = $s.CreateUpdateDownloader(); $d.Updates = $col
                        $dr = $d.Download()
                        if ($dr.ResultCode -ne 2 -and $dr.ResultCode -ne 3) { throw "download falhou (código $($dr.ResultCode))" }
                    }
                    Write-AstraLog "Instalando ($i de $($todo.Count)): $title"
                    $inst = $s.CreateUpdateInstaller(); $inst.Updates = $col
                    $ir = $inst.Install()
                    if ($ir.ResultCode -eq 2 -or $ir.ResultCode -eq 3) {
                        $ok++
                        if ($ir.RebootRequired) { $reboot = $true }
                        Write-AstraLog "  Instalada: $title" 'OK'
                    } else { throw "instalação falhou (código $($ir.ResultCode), HResult $('0x{0:X8}' -f $ir.HResult))" }
                } catch { $fail++; Write-AstraLog "  $title : $($_.Exception.Message)" 'ERRO' }
            }
            Write-AstraLog "Windows Update: $ok instalada(s), $fail com problema." 'OK'
            @{ Ok = $ok; Fail = $fail; Reboot = $reboot }
        })
}

# ---------- Saúde dos discos ----------
function Get-AstraDiskHealth {
    Write-AstraLog 'Discos: lendo a saúde dos SSDs e HDs...'
    $trim = $null
    try { $q = (& fsutil.exe behavior query DisableDeleteNotify 2>$null) -join ' '; if ($q -match 'NTFS DisableDeleteNotify = (\d)') { $trim = ($Matches[1] -eq '0') } } catch { }
    $fail = @{}
    try { foreach ($f in @(Get-CimInstance -Namespace root/wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) { if ($f.PredictFailure) { $fail[$f.InstanceName] = $true } } } catch { }
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId)) {
        $rc = $null
        try { $rc = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
        $media = switch ([string]$d.MediaType) { 'SSD' { 'SSD' } 'HDD' { 'HD' } default { 'Disco' } }
        if ([string]$d.BusType -eq 'NVMe') { $media = 'SSD NVMe' }
        $vol = @()
        try { foreach ($p in @(Get-Partition -DiskNumber ([int]$d.DeviceId) -ErrorAction Stop | Where-Object DriveLetter)) { $vol += "$($p.DriveLetter):" } } catch { }
        $x = @{
            Name = [string]$d.FriendlyName; Media = $media; Bus = [string]$d.BusType
            SizeGb = [math]::Round([double]$d.Size / 1GB); Health = [string]$d.HealthStatus; Op = (@($d.OperationalStatus) -join ', ')
            Temp = $null; Wear = $null; Hours = $null; ReadErr = $null; Drives = ($vol -join ' ')
        }
        if ($rc) {
            if ($rc.Temperature -gt 0) { $x.Temp = [int]$rc.Temperature }
            if ($null -ne $rc.Wear) { $x.Wear = [int]$rc.Wear }
            if ($rc.PowerOnHours -gt 0) { $x.Hours = [int]$rc.PowerOnHours }
            if ($null -ne $rc.ReadErrorsUncorrected) { $x.ReadErr = [int64]$rc.ReadErrorsUncorrected }
        }
        $issues = @()
        if ($x.Health -and $x.Health -ne 'Healthy') { $issues += "o Windows marca este disco como '$($x.Health)'" }
        if ($fail.Count -gt 0 -and $x.Bus -ne 'NVMe') { $issues += 'o SMART de um dos discos SATA avisa que ele pode falhar em breve (confira no CrystalDiskInfo qual é)' }
        if ($x.Wear -ge 80) { $issues += "desgaste em $($x.Wear)%" }
        if ($x.ReadErr -gt 0) { $issues += "$($x.ReadErr) erros de leitura não corrigidos" }
        if ($x.Temp -ge 60) { $issues += "temperatura alta ($($x.Temp) °C)" }
        $x.Issues = $issues
        $x.Level = if ($issues.Count -eq 0) { 'ok' } elseif ($x.Health -ne 'Healthy' -or $x.ReadErr -gt 0 -or $x.Wear -ge 90) { 'ruim' } else { 'atencao' }
        $list.Add($x)
    }
    Write-AstraLog "Discos: $($list.Count) verificado(s)." 'OK'
    return @{ Disks = $list.ToArray(); Trim = $trim }
}

function Enable-AstraTrim {
    & fsutil.exe behavior set DisableDeleteNotify 0 | Out-Null
    Write-AstraLog 'TRIM ativado para SSDs.' 'OK'
}

# ---------- Arquivos duplicados ----------
function Find-AstraDuplicates {
    param([string]$Root, [int64]$MinBytes = 1MB)
    Write-AstraLog "Duplicados: lendo arquivos em $Root (pode demorar em pastas grandes)..."
    $skip = '\\(Windows|Program Files|Program Files \(x86\)|ProgramData|\$Recycle\.Bin|System Volume Information|AppData)\\'
    $bySize = @{}
    $count = 0
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        if (($dir + '\') -match $skip) { continue }
        try { foreach ($s in [IO.Directory]::EnumerateDirectories($dir)) { $a = [IO.File]::GetAttributes($s); if (-not ($a -band [IO.FileAttributes]::ReparsePoint)) { $stack.Push($s) } } } catch { }
        try {
            foreach ($f in [IO.Directory]::EnumerateFiles($dir)) {
                try {
                    $fi = New-Object IO.FileInfo($f)
                    if ($fi.Length -lt $MinBytes) { continue }
                    $count++
                    if (-not $bySize.ContainsKey($fi.Length)) { $bySize[$fi.Length] = New-Object System.Collections.Generic.List[object] }
                    $bySize[$fi.Length].Add($fi)
                } catch { }
            }
        } catch { }
    }
    Write-AstraLog "Duplicados: $count arquivo(s) de 1 MB ou mais. Comparando conteúdo..."
    $sha = [Security.Cryptography.SHA256]::Create()
    $groups = New-Object System.Collections.Generic.List[object]
    $hashOf = {
        param($fi, [int]$Limit)
        $fs = [IO.File]::Open($fi.FullName, 'Open', 'Read', 'ReadWrite')
        try {
            if ($Limit -gt 0) { $buf = New-Object byte[] ([math]::Min($Limit, $fi.Length)); [void]$fs.Read($buf, 0, $buf.Length); return [BitConverter]::ToString($sha.ComputeHash($buf)) }
            return [BitConverter]::ToString($sha.ComputeHash($fs))
        } finally { $fs.Close() }
    }
    foreach ($size in @($bySize.Keys | Sort-Object -Descending)) {
        $cands = $bySize[$size]
        if ($cands.Count -lt 2) { continue }
        # 1º passo: só o começo do arquivo; 2º passo: arquivo inteiro
        $quick = @{}
        foreach ($fi in $cands) { try { $h = & $hashOf $fi 65536; if (-not $quick.ContainsKey($h)) { $quick[$h] = New-Object System.Collections.Generic.List[object] }; $quick[$h].Add($fi) } catch { } }
        foreach ($q in $quick.Values) {
            if ($q.Count -lt 2) { continue }
            $full = @{}
            foreach ($fi in $q) { try { $h = & $hashOf $fi 0; if (-not $full.ContainsKey($h)) { $full[$h] = New-Object System.Collections.Generic.List[object] }; $full[$h].Add($fi) } catch { } }
            foreach ($g in $full.Values) {
                if ($g.Count -lt 2) { continue }
                $files = @($g.ToArray() | Sort-Object LastWriteTime | ForEach-Object { @{ Path = $_.FullName; Date = $_.LastWriteTime.ToString('dd/MM/yyyy') } })
                $groups.Add(@{ Size = [int64]$size; Files = $files; Waste = [int64]$size * ($files.Count - 1) })
                if ($groups.Count -ge 300) { break }
            }
        }
        if ($groups.Count -ge 300) { break }
    }
    $sha.Dispose()
    $waste = [int64]0; foreach ($g in $groups) { $waste += $g.Waste }
    Write-AstraLog "Duplicados: $($groups.Count) grupo(s), $(Format-AstraSize $waste) podem ser liberados." 'OK'
    return @{ Groups = @($groups.ToArray() | Sort-Object { $_.Waste } -Descending); Waste = $waste; Scanned = $count }
}

function Remove-AstraDuplicates {
    param([string[]]$Paths)
    $ok = 0; $fail = 0; $bytes = [int64]0
    foreach ($p in $Paths) {
        try { $len = (Get-Item -LiteralPath $p).Length; Remove-AstraToRecycle -Path $p; $ok++; $bytes += $len }
        catch { $fail++; Write-AstraLog "  $p : $($_.Exception.Message)" 'AVISO' }
    }
    Write-AstraLog "Duplicados: $ok arquivo(s) enviados para a Lixeira ($(Format-AstraSize $bytes))." 'OK'
    return @{ Ok = $ok; Fail = $fail; Bytes = $bytes }
}

# ---------- DNS ----------
function Get-AstraDnsProviders {
    return @(
        @{ Key = 'cloudflare'; Name = 'Cloudflare'; Servers = @('1.1.1.1', '1.0.0.1') }
        @{ Key = 'google'; Name = 'Google'; Servers = @('8.8.8.8', '8.8.4.4') }
        @{ Key = 'quad9'; Name = 'Quad9'; Servers = @('9.9.9.9', '149.112.112.112') }
        @{ Key = 'opendns'; Name = 'OpenDNS'; Servers = @('208.67.222.222', '208.67.220.220') }
        @{ Key = 'adguard'; Name = 'AdGuard (bloqueia anúncios)'; Servers = @('94.140.14.14', '94.140.15.15') }
    )
}

function Get-AstraActiveAdapters {
    $cfg = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' })
    return @($cfg | Where-Object { $_.InterfaceDescription -notmatch 'VPN|TAP|WireGuard|Wintun|Virtual|Hyper-V|Loopback' })
}

function Test-AstraDnsServer {
    param([string]$Server)
    $domains = 'google.com', 'youtube.com', 'wikipedia.org', 'microsoft.com', 'amazon.com', 'netflix.com', 'globo.com', 'github.com'
    $times = @()
    $fails = 0
    foreach ($d in $domains) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { [void](Resolve-DnsName -Name $d -Server $Server -DnsOnly -NoHostsFile -QuickTimeout -Type A -ErrorAction Stop); $sw.Stop(); $times += $sw.Elapsed.TotalMilliseconds }
        catch { $fails++ }
    }
    if ($times.Count -eq 0) { return @{ Ms = $null; Fails = $fails } }
    $sorted = @($times | Sort-Object)
    return @{ Ms = [math]::Round($sorted[[int][math]::Floor($sorted.Count / 2)]); Fails = $fails }
}

function Invoke-AstraDnsBenchmark {
    Write-AstraLog 'DNS: medindo a velocidade de cada servidor na sua internet...'
    $ad = @(Get-AstraActiveAdapters)
    $current = @()
    foreach ($a in $ad) { $current += @(Get-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object { $_.ServerAddresses }) }
    $current = @($current | Where-Object { $_ } | Select-Object -Unique)
    $res = New-Object System.Collections.Generic.List[object]
    if ($current.Count -gt 0) {
        $t = Test-AstraDnsServer $current[0]
        $res.Add(@{ Key = 'atual'; Name = "Atual ($($current -join ', '))"; Servers = $current; Ms = $t.Ms; Fails = $t.Fails; Current = $true })
    }
    foreach ($p in (Get-AstraDnsProviders)) {
        # 2 rodadas: a 1ª aquece o cache do servidor
        [void](Test-AstraDnsServer $p.Servers[0])
        $t = Test-AstraDnsServer $p.Servers[0]
        $x = $p.Clone(); $x.Ms = $t.Ms; $x.Fails = $t.Fails; $x.Current = (@($current) -contains $p.Servers[0])
        $res.Add($x)
        Write-AstraLog "  $($p.Name): $(if ($null -ne $t.Ms) { "$($t.Ms) ms" } else { 'sem resposta' })"
    }
    $sorted = @($res.ToArray() | Sort-Object { if ($null -eq $_.Ms) { 99999 } else { $_.Ms } })
    Write-AstraLog 'DNS: teste concluído.' 'OK'
    return @{ Items = $sorted; Adapters = @($ad | ForEach-Object { $_.InterfaceAlias }) }
}

function Get-AstraDnsBackupPath { return (Join-Path (Get-AstraDataPath) 'dns-backup.json') }

function Set-AstraDns {
    param([string[]]$Servers)
    $bk = Get-AstraDnsBackupPath
    $ad = @(Get-AstraActiveAdapters)
    if ($ad.Count -eq 0) { throw 'Nenhuma conexão de internet ativa encontrada.' }
    if (-not (Test-Path -LiteralPath $bk)) {
        $save = @()
        foreach ($a in $ad) {
            $dhcp = $true
            try { $dhcp = -not (Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($a.NetAdapter.InterfaceGuid)" -Name NameServer -ErrorAction Stop).NameServer } catch { }
            $cur = @(Get-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object { $_.ServerAddresses })
            $save += @{ Alias = $a.InterfaceAlias; Dhcp = $dhcp; Servers = $cur }
        }
        ($save | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $bk -Encoding UTF8
    }
    foreach ($a in $ad) {
        Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -ServerAddresses $Servers -ErrorAction Stop
        Write-AstraLog "DNS de '$($a.InterfaceAlias)' agora é $($Servers -join ', ')." 'OK'
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

function Restore-AstraDns {
    $bk = Get-AstraDnsBackupPath
    if (-not (Test-Path -LiteralPath $bk)) { return $false }
    $items = @(Get-Content -LiteralPath $bk -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
    foreach ($s in $items) {
        $a = Get-NetAdapter -Name $s.Alias -ErrorAction SilentlyContinue
        if (-not $a) { continue }
        if ($s.Dhcp -or -not $s.Servers) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses }
        else { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses @($s.Servers) }
        Write-AstraLog "DNS de '$($s.Alias)' voltou ao que era antes." 'OK'
    }
    Remove-Item -LiteralPath $bk -Force -ErrorAction SilentlyContinue
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    return $true
}

# ---------- Reparo de internet com 1 clique ----------
function Test-AstraInternet {
    $ping = $false; $dns = $false; $web = $false
    try { $ping = [bool](Test-Connection -ComputerName 1.1.1.1 -Count 2 -Quiet -ErrorAction Stop) } catch { }
    try { [void](Resolve-DnsName -Name 'www.microsoft.com' -DnsOnly -QuickTimeout -ErrorAction Stop); $dns = $true } catch { }
    try {
        $r = [Net.WebRequest]::Create('http://www.msftconnecttest.com/connecttest.txt'); $r.Timeout = 6000
        $resp = $r.GetResponse(); $sr = New-Object IO.StreamReader($resp.GetResponseStream()); $txt = $sr.ReadToEnd(); $resp.Close()
        $web = $txt -match 'Microsoft Connect Test'
    } catch { }
    return @{ Ping = $ping; Dns = $dns; Web = $web; Ok = ($ping -and $dns -and $web) }
}

function Repair-AstraInternet {
    Write-AstraLog 'Internet: testando a conexão antes do reparo...'
    $before = Test-AstraInternet
    Write-AstraLog "  Antes: ping $(if ($before.Ping) { 'ok' } else { 'falhou' }), DNS $(if ($before.Dns) { 'ok' } else { 'falhou' }), sites $(if ($before.Web) { 'ok' } else { 'falharam' })"
    Write-AstraLog 'Internet: limpando o cache de DNS...'
    & ipconfig.exe /flushdns | Out-Null
    Write-AstraLog 'Internet: removendo proxy do sistema esquecido (WinHTTP)...'
    & netsh.exe winhttp reset proxy | Out-Null
    Write-AstraLog 'Internet: renovando o endereço IP...'
    & ipconfig.exe /release | Out-Null
    & ipconfig.exe /renew | Out-Null
    Write-AstraLog 'Internet: reiniciando as placas de rede...'
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up')) {
        try { Restart-NetAdapter -Name $a.Name -Confirm:$false -ErrorAction Stop } catch { }
    }
    Start-Sleep -Seconds 8
    & ipconfig.exe /registerdns | Out-Null
    $after = Test-AstraInternet
    for ($i = 0; $i -lt 3 -and -not $after.Ok; $i++) { Start-Sleep -Seconds 4; $after = Test-AstraInternet }
    Write-AstraLog "  Depois: ping $(if ($after.Ping) { 'ok' } else { 'falhou' }), DNS $(if ($after.Dns) { 'ok' } else { 'falhou' }), sites $(if ($after.Web) { 'ok' } else { 'falharam' })" $(if ($after.Ok) { 'OK' } else { 'AVISO' })
    if ($after.Ok -and -not $before.Ok) { return 'Internet consertada. A conexão voltou a funcionar.' }
    if ($after.Ok) { return 'Reparo feito e a internet está funcionando normalmente (ela já estava ok antes do teste).' }
    if ($after.Ping -and -not $after.Dns) { return 'A conexão existe, mas o DNS não responde. Use o Teste de DNS aqui em Ferramentas e escolha outro servidor.' }
    return 'O reparo rápido não resolveu. Tente "Resetar a rede" (pede reinício) ou reinicie o modem/roteador.'
}

# ---------- Manutenção agendada ----------
function Get-AstraMaintPath { return (Join-Path (Get-AstraDataPath) 'maintenance.json') }

function Get-AstraMaintConfig {
    $p = Get-AstraMaintPath
    $cfg = @{ Enabled = $false; Day = 'Sunday'; Hour = 20; Items = @('user-temp', 'win-temp', 'wu-cache', 'do-cache', 'thumbs', 'crash'); LastRun = ''; LastFreed = 0 }
    try {
        if (Test-Path -LiteralPath $p) {
            $j = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in @($cfg.Keys)) { if ($j.PSObject.Properties[$k]) { $cfg[$k] = $j.$k } }
            $cfg.Items = @($cfg.Items)
        }
    } catch { }
    $t = Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção' -ErrorAction SilentlyContinue
    $cfg.Enabled = [bool]$t
    return $cfg
}

function Save-AstraMaintConfig {
    param([hashtable]$Cfg)
    ($Cfg | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath (Get-AstraMaintPath) -Encoding UTF8
}

function Set-AstraMaintSchedule {
    param([bool]$Enabled, [string]$Day, [int]$Hour, [string]$ScriptPath)
    $name = 'Astra Cleaner - Manutenção'
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    $cfg = Get-AstraMaintConfig
    $cfg.Day = $Day; $cfg.Hour = $Hour
    if ($Enabled) {
        if (-not $ScriptPath -or -not (Test-Path -LiteralPath $ScriptPath)) { throw 'Não encontrei o arquivo do Astra para agendar.' }
        # A tarefa roda como administrador. Se apontasse para a pasta onde você baixou o Astra
        # (ex.: D:\ ou Downloads), qualquer programa sem permissão de admin poderia trocar o arquivo
        # e ganhar acesso de admin na próxima execução. Por isso ela usa uma cópia em pasta protegida.
        $safe = Update-AstraMaintCopy -Source $ScriptPath -Force
        $act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$safe`" -Maintenance"
        $trg = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $Day -At ([datetime]::Today.AddHours($Hour))
        $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        $pr = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
        $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
        Register-ScheduledTask -TaskName $name -Action $act -Trigger $trg -Principal $pr -Settings $set -Description 'Limpeza semanal de arquivos temporários feita pelo Astra Cleaner.' -Force | Out-Null
        Write-AstraLog "Manutenção agendada: toda semana, $Day às $($Hour)h." 'OK'
    } else { Write-AstraLog 'Manutenção agendada desligada.' 'OK' }
    Save-AstraMaintConfig $cfg
}

function Get-AstraMaintCopyPath { return (Join-Path (Join-Path (Get-AstraDataPath) 'bin') 'AstraCleaner.ps1') }

# Mantém a cópia protegida usada pela tarefa agendada igual à versão que você abriu
function Update-AstraMaintCopy {
    param([string]$Source, [switch]$Force)
    $dst = Get-AstraMaintCopyPath
    if (-not $Force -and -not (Test-Path -LiteralPath $dst)) { return $null }
    if (-not $Source -or -not (Test-Path -LiteralPath $Source)) { return $dst }
    if ([IO.Path]::GetFullPath($Source) -eq [IO.Path]::GetFullPath($dst)) { return $dst }
    New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
    $same = (Test-Path -LiteralPath $dst) -and ((Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $dst).Hash)
    if (-not $same) { Copy-Item -LiteralPath $Source -Destination $dst -Force }
    return $dst
}

# Executado pela tarefa agendada (sem janela)
function Invoke-AstraMaintenance {
    $cfg = Get-AstraMaintConfig
    Write-AstraLog 'Manutenção agendada: começando a limpeza...'
    $total = [int64]0
    foreach ($c in (Get-AstraCleanupTargets | Where-Object { @($cfg.Items) -contains $_.Id })) {
        try { $total += [int64](Invoke-AstraCleanupTarget -Target $c) } catch { Write-AstraLog "$($c.Name): $($_.Exception.Message)" 'AVISO' }
    }
    Add-AstraFreed -Bytes $total
    $cfg.LastRun = (Get-Date).ToString('dd/MM/yyyy HH:mm'); $cfg.LastFreed = $total
    Save-AstraMaintConfig $cfg
    Write-AstraLog "Manutenção agendada: $(Format-AstraSize $total) liberados." 'OK'
}

# ---------- Backup e restauração de drivers ----------
function Backup-AstraDrivers {
    param([string]$Dest)
    if (-not (Test-Path -LiteralPath $Dest)) { New-Item -ItemType Directory -Path $Dest -Force | Out-Null }
    Write-AstraLog "Drivers: copiando os drivers instalados para $Dest (pode levar alguns minutos)..."
    $out = & pnputil.exe /export-driver * "$Dest" 2>&1
    $code = $LASTEXITCODE
    $n = @(Get-ChildItem -LiteralPath $Dest -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    if ($n -eq 0) {
        Write-AstraLog 'pnputil não exportou nada, tentando com o DISM...' 'AVISO'
        try { Export-WindowsDriver -Online -Destination $Dest -ErrorAction Stop | Out-Null } catch { throw "Falha ao exportar drivers: $($_.Exception.Message)" }
        $n = @(Get-ChildItem -LiteralPath $Dest -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    }
    $size = [int64]0
    foreach ($f in @(Get-ChildItem -LiteralPath $Dest -File -Recurse -ErrorAction SilentlyContinue)) { $size += $f.Length }
    @{ Created = (Get-Date).ToString('dd/MM/yyyy HH:mm'); Computer = $env:COMPUTERNAME; Drivers = $n } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Dest 'astra-drivers.json') -Encoding UTF8
    Write-AstraLog "Drivers: $n driver(s) salvos ($(Format-AstraSize $size))." 'OK'
    return @{ Count = $n; Size = $size; Path = $Dest }
}

function Restore-AstraDrivers {
    param([string]$Source)
    $n = @(Get-ChildItem -LiteralPath $Source -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    if ($n -eq 0) { throw 'Essa pasta não tem drivers (.inf). Escolha a pasta criada pelo backup.' }
    Write-AstraLog "Drivers: instalando $n driver(s) do backup (pode levar vários minutos)..."
    $out = & pnputil.exe /add-driver (Join-Path $Source '*.inf') /subdirs /install 2>&1
    $added = @($out | Where-Object { $_ -match 'Added|Adicionad|successfully|êxito' }).Count
    Write-AstraLog "Drivers: restauração concluída. Pacotes processados: $n." 'OK'
    return @{ Count = $n; Reboot = (@($out | Where-Object { $_ -match 'reboot|reinicia' }).Count -gt 0) }
}

# ---------- Kit pós-formatação ----------
function Get-AstraWingetExport {
    Write-AstraLog 'Kit: listando programas instalados que o winget sabe reinstalar...'
    $tmp = Join-Path (Get-AstraSecureDir -Name 'kit') 'winget-export.json'
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    [void](Invoke-AstraWinget @('export', '-o', $tmp, '--source', 'winget', '--accept-source-agreements', '--disable-interactivity'))
    $ids = @()
    if (Test-Path -LiteralPath $tmp) {
        $j = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($s in @($j.Sources)) { foreach ($p in @($s.Packages)) { if ($p.PackageIdentifier) { $ids += [string]$p.PackageIdentifier } } }
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
    $names = @{}
    foreach ($c in (Get-AstraWingetCatalog)) { $names[$c.Id] = $c.Name }
    $list = @($ids | Sort-Object -Unique | Where-Object { $_ -notmatch '^Microsoft\.(VCRedist|DotNet|UI\.Xaml|VCLibs|WindowsAppRuntime|AppInstaller|Edge|EdgeWebView)' } | ForEach-Object { @{ Id = $_; Name = $(if ($names.ContainsKey($_)) { $names[$_] } else { $_ }) } })
    Write-AstraLog "Kit: $($list.Count) programa(s) encontrados." 'OK'
    return @{ Items = $list }
}
# ===== src\core\Extra.ps1 =====
# Astra Cleaner Optimizations - v1.1: processos ao vivo, tempo de boot por programa, RAM em espera, relatório do PC e Modo Gamer Extremo

# ---------- Processos ao vivo (runspace próprio; só trabalha com a tela aberta) ----------
$Script:AstraProcScript = @'
param($Sync)
$cores = [Environment]::ProcessorCount
$info = @{}
$crit = 'System|Idle|Registry|smss|csrss|wininit|winlogon|services|lsass|lsaiso|svchost|fontdrvhost|dwm|Memory Compression|MsMpEng|audiodg|sihost|ctfmon|SecurityHealthService|spoolsv|explorer|conhost|dllhost|RuntimeBroker|StartMenuExperienceHost|ShellExperienceHost|SearchHost|TextInputHost|taskhostw|WmiPrvSE|NisSrv|MpDefenderCoreService'
while (-not $Sync.Stop) {
    if (-not $Sync.ProcOn) { Start-Sleep -Milliseconds 300; continue }
    try {
        $rows = @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Property Name, IDProcess, PercentProcessorTime, WorkingSetPrivate, IODataBytesPersec -ErrorAction Stop)
        $g = @{}
        foreach ($r in $rows) {
            if ($r.IDProcess -eq 0 -or $r.Name -eq '_Total' -or $r.Name -eq 'Idle') { continue }
            $n = $r.Name -replace '#\d+$', ''
            if (-not $g.ContainsKey($n)) { $g[$n] = @{ Name = $n; Cpu = 0.0; Ram = [int64]0; Io = [int64]0; Count = 0; Pids = New-Object System.Collections.Generic.List[int] } }
            $x = $g[$n]
            $x.Cpu += [double]$r.PercentProcessorTime / $cores
            $x.Ram += [int64]$r.WorkingSetPrivate
            $x.Io += [int64]$r.IODataBytesPersec
            $x.Count++
            $x.Pids.Add([int]$r.IDProcess)
        }
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($x in $g.Values) {
            if (-not $info.ContainsKey($x.Name)) {
                $d = @{ Desc = ''; Path = ''; Company = ''; System = ($x.Name -match "^($crit)$") }
                try {
                    $p = Get-Process -Id $x.Pids[0] -ErrorAction Stop
                    $d.Path = [string]$p.Path
                    $d.Desc = [string]$p.Description
                    $d.Company = [string]$p.Company
                    if ($d.Path -match '(?i)^[A-Z]:\\Windows\\' -and $d.Company -match 'Microsoft') { $d.System = $true }
                } catch { }
                $info[$x.Name] = $d
            }
            $i = $info[$x.Name]
            $list.Add(@{ Name = $x.Name; Desc = $i.Desc; Path = $i.Path; Company = $i.Company; System = $i.System; Cpu = [math]::Round($x.Cpu, 1); Ram = $x.Ram; Io = $x.Io; Count = $x.Count; Pids = $x.Pids.ToArray() })
        }
        $tm = 0; $fm = 0; $sb = 0
        try { $os = Get-CimInstance Win32_OperatingSystem -Property TotalVisibleMemorySize, FreePhysicalMemory -ErrorAction Stop; $tm = [int64]$os.TotalVisibleMemorySize * 1KB; $fm = [int64]$os.FreePhysicalMemory * 1KB } catch { }
        try { $mm = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -Property StandbyCacheNormalPriorityBytes, StandbyCacheReserveBytes, StandbyCacheCoreBytes -ErrorAction Stop; $sb = [int64]$mm.StandbyCacheNormalPriorityBytes + [int64]$mm.StandbyCacheReserveBytes + [int64]$mm.StandbyCacheCoreBytes } catch { }
        $Sync.Procs = @{ At = [DateTime]::Now; List = $list.ToArray(); Total = $rows.Count; TotalMem = $tm; FreeMem = $fm; Standby = $sb }
    } catch { $Sync.Procs = @{ At = [DateTime]::Now; List = @(); Error = $_.Exception.Message } }
    for ($k = 0; $k -lt 15 -and -not $Sync.Stop -and $Sync.ProcOn; $k++) { Start-Sleep -Milliseconds 100 }
}
'@

function Start-AstraProcMonitor {
    if ($Script:ProcMon) { return }
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraProcScript).AddArgument($Script:Sync)
        $Script:ProcMon = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Monitor de processos indisponível: $($_.Exception.Message)" 'AVISO' }
}

function Stop-AstraProcMonitor {
    if ($Script:ProcMon) {
        try { [void]$Script:ProcMon.Handle.AsyncWaitHandle.WaitOne(2500); $Script:ProcMon.PS.Dispose(); $Script:ProcMon.RS.Dispose() } catch { }
    }
}

function Stop-AstraProcessGroup {
    param([int[]]$Pids, [string]$Name)
    $ok = 0; $fail = 0
    foreach ($id in $Pids) {
        try { Stop-Process -Id $id -Force -ErrorAction Stop; $ok++ } catch { $fail++ }
    }
    Write-AstraLog "Fechado: $Name ($ok processo(s)$(if ($fail) { ", $fail não fecharam" }))." $(if ($fail) { 'AVISO' } else { 'OK' })
    return $ok
}

# ---------- Tempo de boot por programa (registro de desempenho do próprio Windows) ----------
function Get-AstraBootImpact {
    $map = @{}
    $boot = $null
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100, 101, 102, 103 } -MaxEvents 500 -ErrorAction Stop)
        foreach ($e in $ev) {
            $x = [xml]$e.ToXml()
            $d = @{}
            foreach ($n in @($x.Event.EventData.Data)) { $d[[string]$n.Name] = [string]$n.'#text' }
            if ($e.Id -eq 100) {
                if (-not $boot -and $d['BootTime']) { $boot = @{ Ms = [int]$d['BootTime']; Post = [int]$d['BootPostBootTime']; When = $e.TimeCreated.ToString('dd/MM/yyyy HH:mm') } }
                continue
            }
            $f = if ($d['FileName']) { $d['FileName'] } else { $d['Name'] }
            if (-not $f) { continue }
            $k = ([IO.Path]::GetFileName($f)).ToLowerInvariant()
            $deg = 0
            if ($d['DegradationTime']) { $deg = [int]$d['DegradationTime'] } elseif ($d['TotalTime']) { $deg = [int]$d['TotalTime'] }
            if (-not $map.ContainsKey($k)) { $map[$k] = @{ Name = $d['FriendlyName']; Total = 0; Count = 0; Max = 0 } }
            $m = $map[$k]
            $m.Total += $deg; $m.Count++
            if ($deg -gt $m.Max) { $m.Max = $deg }
        }
    } catch { }
    foreach ($m in $map.Values) { $m.Avg = [int]($m.Total / [math]::Max(1, $m.Count)) }
    return @{ Map = $map; Boot = $boot }
}

# ---------- Memória em espera (standby) ----------
function Initialize-AstraMemNative {
    if ('AstraMem' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraMem {
    [DllImport("ntdll.dll")] static extern uint NtSetSystemInformation(int infoClass, ref int info, int length);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr h, uint acc, out IntPtr tok);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct TP { public int Count; public long Luid; public int Attr; }
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool dis, ref TP n, int len, IntPtr p, IntPtr r);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    static void Enable(string name) {
        IntPtr t;
        if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) return;
        TP tp = new TP(); tp.Count = 1; tp.Attr = 2;
        LookupPrivilegeValue(null, name, out tp.Luid);
        AdjustTokenPrivileges(t, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
        CloseHandle(t);
    }
    public static uint PurgeStandby() {
        Enable("SeProfileSingleProcessPrivilege");
        int cmd = 4;
        return NtSetSystemInformation(80, ref cmd, 4);
    }
}
'@
}

function Get-AstraStandbyBytes {
    try {
        $m = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop
        return [int64]$m.StandbyCacheNormalPriorityBytes + [int64]$m.StandbyCacheReserveBytes + [int64]$m.StandbyCacheCoreBytes
    } catch { return [int64]-1 }
}

function Clear-AstraStandbyMemory {
    Initialize-AstraMemNative
    $before = Get-AstraStandbyBytes
    $rc = [AstraMem]::PurgeStandby()
    Start-Sleep -Milliseconds 600
    $after = Get-AstraStandbyBytes
    if ($rc -ne 0) { throw ('O Windows recusou (código 0x{0:X8}).' -f $rc) }
    $freed = if ($before -ge 0 -and $after -ge 0) { [math]::Max([int64]0, $before - $after) } else { [int64]0 }
    Write-AstraLog "RAM em espera liberada: $(Format-AstraSize $freed)." 'OK'
    return @{ Freed = $freed; Before = $before; After = $after }
}

# ---------- Relatório do PC ----------
function ConvertTo-AstraHtml { param([string]$T) return [Net.WebUtility]::HtmlEncode([string]$T) }

function New-AstraPcReport {
    param($Findings = @(), $Temps = $null, [string]$Dest = '')
    Write-AstraLog 'Relatório: juntando as informações do PC...'
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $bb = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $bios = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Basic Display|Remote' })
    $ram = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $build = ''
    try { $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop; $build = "$($cv.DisplayVersion) (build $($cv.CurrentBuild).$($cv.UBR))" } catch { }
    $sec = @()
    $sec += , @('Sistema', @(
            @('Windows', "$($os.Caption) $build"),
            @('Ligado desde', $(if ($os) { $os.LastBootUpTime.ToString('dd/MM/yyyy HH:mm') } else { '' })),
            @('Processador', "$($cpu.Name) ($($cpu.NumberOfCores) núcleos / $($cpu.NumberOfLogicalProcessors) threads)"),
            @('Placa-mãe', "$($bb.Manufacturer) $($bb.Product)"),
            @('BIOS', "$($bios.SMBIOSBIOSVersion) de $(if ($bios.ReleaseDate) { ([datetime]$bios.ReleaseDate).ToString('dd/MM/yyyy') })"),
            @('Memória RAM', ("{0} GB em {1} pente(s){2}" -f [math]::Round([double]$cs.TotalPhysicalMemory / 1GB), $ram.Count, $(if ($ram.Count -and $ram[0].ConfiguredClockSpeed) { " a $($ram[0].ConfiguredClockSpeed) MHz" } else { '' })))
        ))
    $g = @()
    foreach ($v in $gpus) { $g += , @('Placa de vídeo', "$($v.Name) · driver $($v.DriverVersion)$(if ($v.DriverDate) { " de $(([datetime]$v.DriverDate).ToString('dd/MM/yyyy'))" })") }
    if ($Temps) {
        if ($null -ne $Temps['Cpu']) { $g += , @('Temperatura CPU', "$($Temps['Cpu']) °C") }
        if ($null -ne $Temps['Gpu']) { $g += , @('Temperatura GPU', "$($Temps['Gpu']) °C (uso $($Temps['GpuLoad'])%)") }
    }
    $sec += , @('Vídeo e temperaturas', $g)
    $dk = @()
    try {
        $dh = Get-AstraDiskHealth
        foreach ($d in @($dh['Disks'])) {
            $st = if ($d.Level -eq 'ok') { 'saúde boa' } else { 'ATENÇÃO: ' + (@($d.Issues) -join '; ') }
            $extra = @()
            if ($null -ne $d.Temp) { $extra += "$($d.Temp) °C" }
            if ($null -ne $d.Wear) { $extra += "desgaste $($d.Wear)%" }
            $dk += , @($d.Name, "$($d.Media) $($d.SizeGb) GB $($d.Drives) · $st$(if ($extra.Count) { ' · ' + ($extra -join ', ') })")
        }
        foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.Size -gt 0 } | Sort-Object DriveLetter)) {
            $dk += , @("Unidade $($v.DriveLetter):", "$(Format-AstraSize $v.SizeRemaining) livres de $(Format-AstraSize $v.Size)")
        }
    } catch { }
    $sec += , @('Discos', $dk)
    $dr = @()
    try {
        $rep = Get-AstraDriverReport
        foreach ($p in @($rep['Problems'])) { $dr += , @("PROBLEMA: $($p.Name)", $p.Why) }
        foreach ($d in @($rep['Main'])) { $dr += , @("$($d.Class): $($d.Name)", "$($d.Provider) $($d.Version) $($d.Date)") }
    } catch { }
    $sec += , @('Drivers', $dr)
    $fi = @()
    foreach ($f in @($Findings)) { if ($f) { $fi += , @("[$($f.Severity)] $($f.Title)", [string]$f.Reason) } }
    if ($fi.Count -eq 0) { $fi += , @('Diagnóstico', 'Nenhum problema encontrado (ou o diagnóstico ainda não rodou).') }
    $sec += , @('Diagnóstico do Astra', $fi)
    $ev = @()
    try {
        $sa = Get-AstraShutdownAnalysis
        if ($sa -and $sa['Summary']) { $ev += , @('Desligamentos inesperados', [string]$sa['Summary']) }
    } catch { }
    try { $bi = Get-AstraBootImpact; if ($bi['Boot']) { $ev += , @('Último boot medido', "$([math]::Round($bi['Boot'].Ms / 1000, 1)) s ($($bi['Boot'].When))") } } catch { }
    if ($ev.Count) { $sec += , @('Estabilidade', $ev) }
    $tw = @()
    try { foreach ($a in @((Get-AstraState).applied)) { $tw += , @([string]$a.name, "aplicado em $($a.appliedAt)") } } catch { }
    if ($tw.Count) { $sec += , @('Otimizações aplicadas pelo Astra', $tw) }

    # Texto simples (para colar em fórum) e HTML
    $txt = New-Object System.Text.StringBuilder
    [void]$txt.AppendLine("Relatório do PC - Astra Cleaner $AstraVersion - $((Get-Date).ToString('dd/MM/yyyy HH:mm'))")
    $html = New-Object System.Text.StringBuilder
    [void]$html.Append('<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Relatório do PC</title><style>body{background:#0b0b0c;color:#ececee;font-family:Segoe UI,Arial,sans-serif;margin:0;padding:40px}h1{font-weight:600;margin:0 0 4px}p.s{color:#8a8a93;margin:0 0 28px}section{background:#131315;border:1px solid #202023;border-radius:16px;padding:18px 22px;margin-bottom:16px}h2{font-size:13px;letter-spacing:.08em;text-transform:uppercase;color:#6b7fa8;margin:0 0 10px}table{width:100%;border-collapse:collapse}td{padding:7px 0;border-top:1px solid #1d1d20;vertical-align:top;font-size:14px}td.k{color:#8a8a93;width:34%;padding-right:16px}tr:first-child td{border-top:0}.w{color:#facc15}</style></head><body>')
    [void]$html.Append("<h1>Relatório do PC</h1><p class=""s"">$(ConvertTo-AstraHtml $env:COMPUTERNAME) · gerado pelo Astra Cleaner $AstraVersion em $((Get-Date).ToString('dd/MM/yyyy HH:mm'))</p>")
    foreach ($s in $sec) {
        if (@($s[1]).Count -eq 0) { continue }
        [void]$txt.AppendLine(''); [void]$txt.AppendLine("== $($s[0]) ==")
        [void]$html.Append("<section><h2>$(ConvertTo-AstraHtml $s[0])</h2><table>")
        foreach ($r in @($s[1])) {
            [void]$txt.AppendLine("$($r[0]): $($r[1])")
            $cls = if ("$($r[0]) $($r[1])" -match 'PROBLEMA|ATENÇÃO|\[alta\]') { ' class="w"' } else { '' }
            [void]$html.Append("<tr><td class=""k"">$(ConvertTo-AstraHtml $r[0])</td><td$cls>$(ConvertTo-AstraHtml $r[1])</td></tr>")
        }
        [void]$html.Append('</table></section>')
    }
    [void]$html.Append('</body></html>')
    if (-not $Dest) { $Dest = [Environment]::GetFolderPath('Desktop') }
    $file = Join-Path $Dest ("Relatorio-PC-$env:COMPUTERNAME-$(Get-Date -Format 'yyyyMMdd-HHmm').html")
    [IO.File]::WriteAllText($file, $html.ToString(), (New-Object System.Text.UTF8Encoding($true)))
    Write-AstraLog "Relatório salvo em $file" 'OK'
    return @{ File = $file; Text = $txt.ToString() }
}

# ---------- Modo Gamer Extremo ----------
# Serviços que continuam iniciando sozinhos no "mínimo absoluto"
function Get-AstraEssentialServices {
    return @('AudioEndpointBuilder', 'Audiosrv', 'BFE', 'BrokerInfrastructure', 'CoreMessagingRegistrar', 'CryptSvc', 'DcomLaunch', 'Dhcp', 'Dnscache', 'EventLog', 'EventSystem',
        'FontCache', 'gpsvc', 'KeyIso', 'LanmanWorkstation', 'LSM', 'mpssvc', 'NlaSvc', 'nsi', 'netprofm', 'Power', 'ProfSvc', 'RpcEptMapper', 'RpcSs', 'SamSs', 'Schedule',
        'SecurityHealthService', 'SENS', 'ShellHWDetection', 'sppsvc', 'StateRepository', 'SystemEventsBroker', 'Themes', 'TimeBrokerSvc', 'UserManager', 'Wcmsvc', 'WinDefend',
        'WinHttpAutoProxySvc', 'Winmgmt', 'WlanSvc', 'WpnService', 'wscsvc', 'NcbService', 'tiledatamodelsvc', 'camsvc', 'Appinfo', 'DispBrokerDesktopSvc', 'DisplayEnhancementService',
        'Spooler', 'TokenBroker', 'AppIDSvc', 'mpsdrv', 'WdNisSvc', 'Sense', 'iphlpsvc', 'TrustedInstaller', 'msiserver', 'DeviceInstall', 'DsmSvc', 'PlugPlay', 'VaultSvc', 'SgrmBroker', 'LxpSvc')
}

function Get-AstraMinimalServiceTweak {
    $keep = @{}
    foreach ($n in (Get-AstraEssentialServices)) { $keep[$n.ToLowerInvariant()] = $true }
    $list = @()
    foreach ($s in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
        if ($s.StartMode -ne 'Auto') { continue }
        if ($s.Name -match '_[0-9a-f]{4,}$') { continue }                    # serviços por usuário
        if ([string]$s.PathName -notmatch '(?i)\\Windows\\system32\\svchost\.exe') { continue }  # só serviços do próprio Windows
        if ($keep.ContainsKey($s.Name.ToLowerInvariant())) { continue }
        $list += [pscustomobject]@{ name = $s.Name; startup = 'Manual' }
    }
    $t = $AstraTweaks | Where-Object { $_.id -eq 'ext-minimo' } | Select-Object -First 1
    Write-AstraLog "Mínimo absoluto: $($list.Count) serviço(s) do Windows vão para Manual."
    return [pscustomobject]@{ id = 'ext-minimo'; name = $t.name; category = 'Extremo'; reboot = $true; services = $list }
}

function Get-AstraRunningServiceCount { return @(Get-CimInstance Win32_Service -Filter "State='Running'" -ErrorAction SilentlyContinue).Count }

function Get-AstraExtremeOneDrive {
    $paths = @("$env:SystemRoot\SysWOW64\OneDriveSetup.exe", "$env:SystemRoot\System32\OneDriveSetup.exe")
    $paths += @(Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\OneDrive\*\OneDriveSetup.exe" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $paths += @(Get-ChildItem -Path "$env:ProgramFiles\Microsoft OneDrive\*\OneDriveSetup.exe" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    return @($paths | Where-Object { Test-Path -LiteralPath $_ })
}

function Remove-AstraOneDrive {
    Write-AstraLog 'Removendo o OneDrive (seus arquivos na nuvem continuam salvos online)...'
    Get-Process OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $setup = Get-AstraExtremeOneDrive | Select-Object -First 1
    if ($setup) {
        $p = Start-Process -FilePath $setup -ArgumentList '/uninstall' -Wait -PassThru -WindowStyle Hidden
        Write-AstraLog "OneDrive removido (código $($p.ExitCode)). Para voltar: Baixar programas > busque OneDrive, ou winget install Microsoft.OneDrive." 'OK'
        return $true
    }
    try { $r = Invoke-AstraWinget @('uninstall', '--id', 'Microsoft.OneDrive', '-e', '--silent', '--accept-source-agreements', '--disable-interactivity'); if ($r.Code -eq 0) { Write-AstraLog 'OneDrive removido pelo winget.' 'OK'; return $true } } catch { }
    Write-AstraLog 'OneDrive não encontrado ou não pôde ser removido.' 'AVISO'
    return $false
}

# ---------------- Remover o Edge (mantém o WebView2) ----------------
# Método baseado no script UninstallEdge.ps1 de ave9858 (CC0-1.0): usa o desinstalador oficial do Edge.

function Get-AstraEdgeInfo {
    $edgeGuid = '{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}'; $wvGuid = '{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
    $uninst = $null; $ver = $null; $wv = $null
    try {
        $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
        $k = $hk.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft Edge')
        if ($k) { $uninst = [string]$k.GetValue('UninstallString'); $ver = [string]$k.GetValue('DisplayVersion'); $k.Close() }
        $c = $hk.OpenSubKey("SOFTWARE\Microsoft\EdgeUpdate\Clients\$wvGuid")
        if ($c) { $v = [string]$c.GetValue('pv'); if ($v -and $v -ne '0.0.0.0') { $wv = $v }; $c.Close() }
        $hk.Close()
    } catch { }
    if (-not $wv) {
        $d = Get-ChildItem -Path "${env:ProgramFiles(x86)}\Microsoft\EdgeWebView\Application\*\msedgewebview2.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($d) { $wv = $d.Directory.Name }
    }
    $exe = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $blocked = $false
    try { $blocked = ((Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -ErrorAction Stop)."Install$edgeGuid" -eq 0) } catch { }
    return [pscustomobject]@{ Installed = [bool]($uninst -or $exe); Version = $ver; UninstallString = $uninst; WebView2 = $wv; Blocked = $blocked }
}

function Set-AstraEdgeBlock {
    param([bool]$On)
    $p = 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate'
    if ($On) {
        if (-not (Test-Path $p)) { [void](New-Item -Path $p -Force) }
        # 0 = não instalar o Edge; 1 = WebView2 continua podendo instalar e atualizar
        Set-ItemProperty -Path $p -Name "Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}" -Value 0 -Type DWord
        Set-ItemProperty -Path $p -Name "Install{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -Value 1 -Type DWord
        Set-ItemProperty -Path $p -Name "Update{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -Value 1 -Type DWord
        Set-ItemProperty -Path $p -Name 'CreateDesktopShortcutDefault' -Value 0 -Type DWord
        $e = 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate'
        if (-not (Test-Path $e)) { [void](New-Item -Path $e -Force) }
        Set-ItemProperty -Path $e -Name 'DoNotUpdateToEdgeWithChromium' -Value 1 -Type DWord
    } else {
        foreach ($n in "Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}", 'CreateDesktopShortcutDefault') { Remove-ItemProperty -Path $p -Name $n -ErrorAction SilentlyContinue }
        Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate' -Name 'DoNotUpdateToEdgeWithChromium' -ErrorAction SilentlyContinue
    }
}

function Invoke-AstraEdgeUninstaller {
    param([string]$Command)
    # O desinstalador do Edge só aceita rodar em certas condições; isto reproduz essas condições (método CC0 de ave9858)
    $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
    $ms = $hk.OpenSubKey('SOFTWARE\Microsoft', $true)
    try {
        $cs = $ms.OpenSubKey('EdgeUpdate\ClientState\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}', $true)
        if ($cs) { if ($null -ne $cs.GetValue('experiment_control_labels')) { $cs.DeleteValue('experiment_control_labels') }; $cs.Close() }
        $dev = $ms.CreateSubKey('EdgeUpdateDev'); $dev.SetValue('AllowUninstall', ''); $dev.Close()
    } catch { Write-AstraLog "Registro do Edge: $($_.Exception.Message)" 'AVISO' }
    $tmp = "$env:SystemRoot\SystemTemp"
    if (-not (Test-Path -LiteralPath $tmp)) { $tmp = (New-Item -Path "$env:SystemRoot\Temp\$([Guid]::NewGuid().Guid)" -ItemType Directory).FullName }
    $fake = Join-Path $tmp 'dllhost.exe'
    $uwp = "$env:SystemRoot\SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe"
    $made = $false
    try {
        Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $fake -Force
        if (-not (Test-Path -LiteralPath $uwp)) { [void](New-Item -Path $uwp -ItemType Directory -ErrorAction SilentlyContinue); $made = $true }
        if (-not (Test-Path -LiteralPath "$uwp\MicrosoftEdge.exe")) { [void](New-Item -Path "$uwp\MicrosoftEdge.exe" -ItemType File -ErrorAction SilentlyContinue) }
        Start-Process -FilePath $fake -ArgumentList "/c $Command --force-uninstall" -WindowStyle Hidden -Wait
    } finally {
        Remove-Item -LiteralPath "$uwp\MicrosoftEdge.exe" -Force -ErrorAction SilentlyContinue
        if ($made) { Remove-Item -LiteralPath $uwp -Force -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $fake -Force -ErrorAction SilentlyContinue
        try { $ms.Close(); $hk.Close() } catch { }
    }
    Start-Sleep -Seconds 2
}

function Get-AstraWebViewUninstall {
    try {
        $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
        $k = $hk.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft EdgeWebView')
        $u = if ($k) { [string]$k.GetValue('UninstallString') } else { $null }
        if ($k) { $k.Close() }; $hk.Close()
        return $u
    } catch { return $null }
}

function Remove-AstraEdge {
    param([bool]$RemoveWebView = $false)
    $info = Get-AstraEdgeInfo
    $edgeOk = $true; $wvOk = $null
    if ($info.Installed) {
        if (-not $info.WebView2 -and -not $RemoveWebView) {
            Write-AstraLog 'WebView2 não encontrado separado do Edge. Instalando antes, para nenhum programa parar de funcionar...'
            try { [void](Invoke-AstraWinget @('install', '--id', 'Microsoft.EdgeWebView2Runtime', '-e', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')) } catch { }
            $info = Get-AstraEdgeInfo
            if (-not $info.WebView2) { Write-AstraLog 'Não consegui instalar o WebView2 sozinho. Cancelado para não quebrar programas que dependem dele.' 'ERRO'; return @{ Ok = $false; Reason = 'webview' } }
        }
        if (-not $info.UninstallString) { Write-AstraLog 'Não achei o desinstalador do Edge no registro.' 'ERRO'; return @{ Ok = $false; Reason = 'nouninst' } }
        Write-AstraLog "Removendo o Microsoft Edge $($info.Version)$(if (-not $RemoveWebView) { " (o WebView2 $($info.WebView2) fica)" })..."
        Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Invoke-AstraEdgeUninstaller -Command $info.UninstallString
        $edgeOk = -not (Get-AstraEdgeInfo).UninstallString
    } else { Write-AstraLog 'O Microsoft Edge já não está instalado.' 'OK' }
    if ($RemoveWebView) {
        $wu = Get-AstraWebViewUninstall
        if ($wu) {
            Write-AstraLog 'Removendo também o WebView2 (programas que precisam dele podem pedir para instalar de novo)...'
            Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Invoke-AstraEdgeUninstaller -Command $wu
            $wvOk = -not (Get-AstraWebViewUninstall)
            if ($wvOk) { Write-AstraLog 'WebView2 removido. Se algum app parar de abrir, instale de novo em Baixar programas > Componentes.' 'OK' } else { Write-AstraLog 'O desinstalador do WebView2 não concluiu.' 'AVISO' }
        } else { $wvOk = $true }
    }
    Set-AstraEdgeBlock $true
    foreach ($l in @("$env:PUBLIC\Desktop\Microsoft Edge.lnk", "$env:USERPROFILE\Desktop\Microsoft Edge.lnk", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Microsoft Edge.lnk", "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Microsoft Edge.lnk")) {
        Remove-Item -LiteralPath $l -Force -ErrorAction SilentlyContinue
    }
    $after = Get-AstraEdgeInfo
    if (-not $edgeOk) {
        Write-AstraLog 'O desinstalador do Edge não terminou a remoção. Reinicie o PC e tente de novo.' 'ERRO'
        return @{ Ok = $false; Reason = 'failed'; WebView2 = $after.WebView2; WebViewRemoved = $wvOk }
    }
    Write-AstraLog "Microsoft Edge removido. $(if ($after.WebView2) { "WebView2 continua instalado ($($after.WebView2))." } else { 'WebView2 não está instalado.' }) Reinstalação automática do Edge bloqueada." 'OK'
    return @{ Ok = $true; WebView2 = $after.WebView2; WebViewRemoved = $wvOk }
}

function Install-AstraEdge {
    Write-AstraLog 'Liberando e reinstalando o Microsoft Edge...'
    Set-AstraEdgeBlock $false
    $r = $null
    try { $r = Invoke-AstraWinget @('install', '--id', 'Microsoft.Edge', '-e', '--silent', '--force', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') } catch { Write-AstraLog $_.Exception.Message 'ERRO' }
    $ok = (Get-AstraEdgeInfo).Installed
    if ($ok) { Write-AstraLog 'Microsoft Edge reinstalado.' 'OK' } else { Write-AstraLog "Não consegui reinstalar pelo winget (código $(if ($r) { $r.Code })). Baixe em microsoft.com/edge." 'ERRO' }
    return @{ Ok = $ok }
}

function Invoke-AstraExtreme {
    param([string[]]$TweakIds, [string[]]$Pkgs, [bool]$OneDrive, [bool]$Edge, [bool]$EdgeWebView)
    Write-AstraLog 'Modo Gamer Extremo: criando ponto de restauração (obrigatório neste modo)...'
    [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do Modo Gamer Extremo')
    $ok = 0; $fail = 0
    foreach ($id in @($TweakIds)) {
        if (-not $id) { continue }
        $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if (-not $t) { continue }
        if ($t.special -eq 'svc-minimal') { $t = Get-AstraMinimalServiceTweak }
        Write-AstraLog "Aplicando: $($t.name)..."
        try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } } catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    $apps = @{ Ok = 0; Fail = 0 }
    if (@($Pkgs).Count -gt 0) { $apps = Remove-AstraBloat -Packages $Pkgs }
    $od = $false
    if ($OneDrive) { $od = Remove-AstraOneDrive }
    $ed = $null
    if ($Edge) { $ed = Remove-AstraEdge -RemoveWebView $EdgeWebView }
    Write-AstraLog "Modo Gamer Extremo concluído: $ok ajuste(s) aplicado(s), $fail com problema, $($apps.Ok) app(s) removido(s)." 'OK'
    return @{ Ok = $ok; Fail = $fail; Apps = $apps.Ok; OneDrive = $od; Edge = $ed; Running = (Get-AstraRunningServiceCount) }
}
# ===== src\core\Game.ps1 =====
# Astra Cleaner Optimizations - v1.2: checagem para jogos (FPS e input lag)
# Foca no que muda FPS de verdade: RAM com XMP/EXPO e em dual channel, monitor na taxa certa,
# placa de vídeo no link PCIe certo, configurações de latência da NVIDIA e modo MSI.

# ---------- Monitores (taxa de atualização) ----------
function Initialize-AstraDisplayNative {
    if ('AstraDisplay' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class AstraDisplay {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion; public short dmDriverVersion; public short dmSize; public short dmDriverExtra;
        public int dmFields;
        public int dmPositionX; public int dmPositionY; public int dmDisplayOrientation; public int dmDisplayFixedOutput;
        public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels; public int dmBitsPerPel; public int dmPelsWidth; public int dmPelsHeight;
        public int dmDisplayFlags; public int dmDisplayFrequency;
        public int dmICMMethod; public int dmICMIntent; public int dmMediaType; public int dmDitherType;
        public int dmReserved1; public int dmReserved2; public int dmPanningWidth; public int dmPanningHeight;
    }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplayDevices(string dev, uint num, ref DISPLAY_DEVICE dd, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, uint flags, IntPtr lParam);

    public class Info { public string Device; public string Adapter; public string Monitor; public int Width; public int Height; public int Hz; public int MaxHz; }

    public static List<Info> List() {
        var res = new List<Info>();
        for (uint i = 0; i < 16; i++) {
            var dd = new DISPLAY_DEVICE(); dd.cb = Marshal.SizeOf(dd);
            if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
            if ((dd.StateFlags & 1) == 0) continue; // não está ligado à área de trabalho
            var cur = new DEVMODE(); cur.dmSize = (short)Marshal.SizeOf(cur);
            if (!EnumDisplaySettings(dd.DeviceName, -1, ref cur)) continue;
            var info = new Info { Device = dd.DeviceName, Adapter = dd.DeviceString, Width = cur.dmPelsWidth, Height = cur.dmPelsHeight, Hz = cur.dmDisplayFrequency, MaxHz = cur.dmDisplayFrequency };
            var mon = new DISPLAY_DEVICE(); mon.cb = Marshal.SizeOf(mon);
            if (EnumDisplayDevices(dd.DeviceName, 0, ref mon, 0)) info.Monitor = mon.DeviceString;
            var m = new DEVMODE(); m.dmSize = (short)Marshal.SizeOf(m);
            for (int k = 0; EnumDisplaySettings(dd.DeviceName, k, ref m); k++) {
                if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight && m.dmBitsPerPel == cur.dmBitsPerPel && m.dmDisplayFrequency > info.MaxHz) info.MaxHz = m.dmDisplayFrequency;
            }
            res.Add(info);
        }
        return res;
    }

    public static int SetHz(string device, int hz) {
        var cur = new DEVMODE(); cur.dmSize = (short)Marshal.SizeOf(cur);
        if (!EnumDisplaySettings(device, -1, ref cur)) return -100;
        cur.dmDisplayFrequency = hz;
        cur.dmFields = 0x400000; // DM_DISPLAYFREQUENCY
        return ChangeDisplaySettingsEx(device, ref cur, IntPtr.Zero, 1, IntPtr.Zero); // CDS_UPDATEREGISTRY
    }
}
'@
}

function Get-AstraDisplays {
    Initialize-AstraDisplayNative
    $edidMax = @()
    try {
        foreach ($m in @(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorListedSupportedSourceModes -ErrorAction Stop)) {
            $best = 0
            foreach ($s in @($m.MonitorSourceModes)) { if ($s.VerticalRefreshRateDenominator -gt 0) { $hz = [math]::Round($s.VerticalRefreshRateNumerator / $s.VerticalRefreshRateDenominator); if ($hz -gt $best) { $best = $hz } } }
            $edidMax += $best
        }
    } catch { }
    $list = @()
    $ds = @([AstraDisplay]::List())
    foreach ($d in $ds) {
        $edid = if ($ds.Count -eq 1 -and $edidMax.Count -ge 1) { ($edidMax | Measure-Object -Maximum).Maximum } else { 0 }
        $list += @{ Device = $d.Device; Adapter = $d.Adapter; Monitor = $d.Monitor; Width = $d.Width; Height = $d.Height; Hz = $d.Hz; MaxHz = $d.MaxHz; EdidHz = [int]$edid }
    }
    return $list
}

function Set-AstraDisplayHz {
    param([string]$Device, [int]$Hz)
    Initialize-AstraDisplayNative
    $rc = [AstraDisplay]::SetHz($Device, $Hz)
    if ($rc -ne 0) { throw "O Windows não aceitou $Hz Hz (código $rc)." }
    Write-AstraLog "Monitor $Device agora em $Hz Hz." 'OK'
}

# ---------- Memória RAM ----------
function Get-AstraRamRatedFromPart {
    param([string]$Part)
    $p = ([string]$Part).Trim().ToUpperInvariant()
    if (-not $p) { return 0 }
    $m = [regex]::Match($p, '(?<!\d)(2400|2666|2800|2933|3000|3200|3333|3466|3600|3733|3800|3866|4000|4133|4266|4400|4600|4800|5200|5600|6000|6200|6400|6600|6800|7200|7600|8000)(?!\d)')
    if ($m.Success) { return [int]$m.Groups[1].Value }
    $m = [regex]::Match($p, '(?:HX|KF|KVR)[45](\d{2})C')   # Kingston / HyperX: KF432C16 = 3200
    if ($m.Success) { return [int]$m.Groups[1].Value * 100 }
    return 0
}

function Get-AstraRamInfo {
    $mods = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    if ($mods.Count -eq 0) { return $null }
    $cur = [int](($mods | Measure-Object -Property ConfiguredClockSpeed -Minimum).Minimum)
    $jedec = [int](($mods | Measure-Object -Property Speed -Maximum).Maximum)
    $type = switch ([int]$mods[0].SMBIOSMemoryType) { 26 { 'DDR4' } 34 { 'DDR5' } 24 { 'DDR3' } default { 'DDR' } }
    $rated = 0
    foreach ($m in $mods) { $r = Get-AstraRamRatedFromPart $m.PartNumber; if ($r -gt $rated) { $rated = $r } }
    $chans = @()
    foreach ($m in $mods) {
        $t = "$($m.BankLabel) $($m.DeviceLocator)".ToUpperInvariant()
        $c = $null
        if ($t -match 'CHANNEL\s*([A-H])') { $c = $Matches[1] }
        elseif ($t -match 'DIMM[_ ]?([A-H])\d') { $c = $Matches[1] }
        elseif ($t -match '(?<![A-Z])([A-H])[12](?!\d)') { $c = $Matches[1] }
        $chans += $c
    }
    $known = @($chans | Where-Object { $_ })
    $sameChannel = ($mods.Count -ge 2 -and $known.Count -eq $mods.Count -and @($known | Select-Object -Unique).Count -eq 1)
    $totalGb = [math]::Round((($mods | Measure-Object -Property Capacity -Sum).Sum) / 1GB)
    return @{
        Count = $mods.Count; TotalGb = $totalGb; Type = $type; Current = $cur; Jedec = $jedec; Rated = $rated
        Parts = @($mods | ForEach-Object { "$($_.Manufacturer) $([string]$_.PartNumber)".Trim() } | Select-Object -Unique)
        Slots = @($mods | ForEach-Object { "$($_.DeviceLocator)" })
        SameChannel = $sameChannel
    }
}

# ---------- Placa de vídeo: link PCIe ----------
function Get-AstraGpuLink {
    $list = @()
    foreach ($g in @(Get-PnpDevice -Class Display -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' })) {
        $p = @{}
        try {
            foreach ($x in @(Get-PnpDeviceProperty -InstanceId $g.InstanceId -KeyName 'DEVPKEY_PciDevice_CurrentLinkWidth', 'DEVPKEY_PciDevice_MaxLinkWidth', 'DEVPKEY_PciDevice_CurrentLinkSpeed', 'DEVPKEY_PciDevice_MaxLinkSpeed' -ErrorAction Stop)) { $p[$x.KeyName] = $x.Data }
        } catch { }
        $gen = { param($v) switch ([int]$v) { 1 { '1.0' } 2 { '2.0' } 3 { '3.0' } 4 { '4.0' } 5 { '5.0' } default { '?' } } }
        $list += @{
            Name = $g.FriendlyName; InstanceId = $g.InstanceId
            CurWidth = [int]$p['DEVPKEY_PciDevice_CurrentLinkWidth']; MaxWidth = [int]$p['DEVPKEY_PciDevice_MaxLinkWidth']
            CurGen = (& $gen $p['DEVPKEY_PciDevice_CurrentLinkSpeed']); MaxGen = (& $gen $p['DEVPKEY_PciDevice_MaxLinkSpeed'])
        }
    }
    return $list
}

# ---------- Modo MSI (Message Signaled Interrupts) ----------
function Get-AstraMsiPath { param([string]$InstanceId) return "HKLM\SYSTEM\CurrentControlSet\Enum\$InstanceId\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties" }

function Get-AstraMsiDevices {
    $list = @()
    $devs = @(Get-PnpDevice -Class Display -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' })
    $devs += @(Get-PnpDevice -Class Net -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' -and $_.Status -eq 'OK' })
    foreach ($d in $devs) {
        $path = Get-AstraMsiPath $d.InstanceId
        $v = Get-AstraRegValue -Path $path -Name 'MSISupported'
        $hasKey = Test-AstraRegKey -Path "HKLM\SYSTEM\CurrentControlSet\Enum\$($d.InstanceId)\Device Parameters\Interrupt Management"
        $list += @{ Name = $d.FriendlyName; Class = $(if ($d.Class -eq 'Display') { 'Placa de vídeo' } else { 'Rede' }); InstanceId = $d.InstanceId; On = ($v.Exists -and [int]$v.Value -eq 1); CanSet = $hasKey }
    }
    return $list
}

function Get-AstraMsiTweak {
    param($Dev)
    $id = 'msi-' + (([BitConverter]::ToString(([Security.Cryptography.MD5]::Create()).ComputeHash([Text.Encoding]::UTF8.GetBytes($Dev.InstanceId)))) -replace '-', '').Substring(0, 10).ToLowerInvariant()
    return [pscustomobject]@{ id = $id; name = "Modo MSI: $($Dev.Name)"; category = 'Jogos'; reboot = $true; registry = @([pscustomobject]@{ path = (Get-AstraMsiPath $Dev.InstanceId); name = 'MSISupported'; type = 'DWord'; value = 1 }) }
}

function Enable-AstraMsi {
    param([object[]]$Devices)
    $ok = 0; $fail = 0
    foreach ($d in $Devices) {
        $t = Get-AstraMsiTweak $d
        Write-AstraLog "Ligando o modo MSI: $($d.Name)..."
        try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } } catch { $fail++; Write-AstraLog "  $($d.Name): $($_.Exception.Message)" 'ERRO' }
    }
    return @{ Ok = $ok; Fail = $fail }
}

# ---------- NVIDIA: configurações de latência pelo NVIDIA Profile Inspector ----------
function Get-AstraNpiDir { return (Join-Path (Get-AstraDataPath) 'tools\nvidiaProfileInspector') }

function Install-AstraNpi {
    $dir = Get-AstraNpiDir
    $exe = Join-Path $dir 'nvidiaProfileInspector.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $tmp = Get-AstraSecureDir -Name 'npi'
    $zip = Join-Path $tmp 'nvidiaProfileInspector.zip'
    Write-AstraLog 'NVIDIA: baixando o NVIDIA Profile Inspector 3.0.2.1 do GitHub oficial do autor (Orbmu2k)...'
    # Versão fixa + SHA-256 conferido: se o arquivo for trocado no caminho, o Astra recusa
    Get-AstraFileFromWeb -Url 'https://github.com/Orbmu2k/nvidiaProfileInspector/releases/download/v3.0.2.1/nvidiaProfileInspector.zip' -OutFile $zip
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    if ($hash -ne '88DCF3514111E8DE630688467C03C36D8C2A8AD9EBC8073F27C069F82B75BB40') {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        throw "O arquivo baixado do Profile Inspector não confere (SHA-256 $hash). Por segurança não foi usado."
    }
    Expand-Archive -LiteralPath $zip -DestinationPath $dir -Force
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path -LiteralPath $exe)) { throw 'O pacote baixado não tem o nvidiaProfileInspector.exe.' }
    return $exe
}

function Get-AstraNvidiaSettings {
    param([switch]$Default)
    # IDs conferidos na lista do próprio Profile Inspector
    if ($Default) {
        return @(
            @{ Name = 'Power Management - Mode'; Id = 0x1057EB71; Value = 5 }
            @{ Name = 'Ultra Low Latency - CPL State'; Id = 0x0005F543; Value = 0 }
            @{ Name = 'Ultra Low Latency - Enabled'; Id = 0x10835000; Value = 0 }
            @{ Name = 'Maximum Pre-Rendered Frames'; Id = 0x007BA09E; Value = 0 }
            @{ Name = 'Texture Filtering - Quality'; Id = 0x00CE2691; Value = 0 }
            @{ Name = 'Shader Cache - Cache Size'; Id = 0x00AC8497; Value = 0x1000 }
        )
    }
    return @(
        @{ Name = 'Power Management - Mode'; Id = 0x1057EB71; Value = 1 }        # Preferir desempenho máximo
        @{ Name = 'Ultra Low Latency - CPL State'; Id = 0x0005F543; Value = 2 }  # Modo de baixa latência: Ultra
        @{ Name = 'Ultra Low Latency - Enabled'; Id = 0x10835000; Value = 1 }
        @{ Name = 'Maximum Pre-Rendered Frames'; Id = 0x007BA09E; Value = 1 }
        @{ Name = 'Texture Filtering - Quality'; Id = 0x00CE2691; Value = 20 }   # Alto desempenho
        @{ Name = 'Shader Cache - Cache Size'; Id = 0x00AC8497; Value = 0xFFFFFFFF }  # Cache de shaders ilimitado
    )
}

function Set-AstraNvidiaLatency {
    param([switch]$Restore)
    $exe = Install-AstraNpi
    $dir = Split-Path -Parent $exe
    if (-not $Restore) {
        Write-AstraLog 'NVIDIA: salvando um backup das suas configurações personalizadas...'
        try { Start-Process -FilePath $exe -ArgumentList '-exportCustomized' -WorkingDirectory $dir -Wait -WindowStyle Hidden } catch { }
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<?xml version="1.0" encoding="utf-16"?><ArrayOfProfile><Profile><ProfileName>Base Profile</ProfileName><Executeables /><Settings>')
    foreach ($s in (Get-AstraNvidiaSettings -Default:$Restore)) {
        [void]$sb.Append("<ProfileSetting><SettingNameInfo>$($s.Name)</SettingNameInfo><SettingID>$([uint32]$s.Id)</SettingID><SettingValue>$([uint32]$s.Value)</SettingValue><ValueType>Dword</ValueType></ProfileSetting>")
    }
    [void]$sb.Append('</Settings></Profile></ArrayOfProfile>')
    $nip = Join-Path $dir $(if ($Restore) { 'astra-padrao.nip' } else { 'astra-baixa-latencia.nip' })
    [IO.File]::WriteAllText($nip, $sb.ToString(), [Text.Encoding]::Unicode)
    Write-AstraLog "NVIDIA: aplicando $(if ($Restore) { 'os valores padrão' } else { 'o perfil de baixa latência' }) no perfil global..."
    $p = Start-Process -FilePath $exe -ArgumentList "-silentImport `"$nip`"" -WorkingDirectory $dir -Wait -PassThru -WindowStyle Hidden
    $state = Join-Path (Get-AstraDataPath) 'nvidia-latency.json'
    if ($Restore) { Remove-Item -LiteralPath $state -Force -ErrorAction SilentlyContinue }
    else { (@{ Applied = (Get-Date).ToString('dd/MM/yyyy HH:mm') } | ConvertTo-Json) | Set-Content -LiteralPath $state -Encoding UTF8 }
    Write-AstraLog "NVIDIA: concluído (código $($p.ExitCode))." 'OK'
    return $true
}

function Test-AstraNvidiaLatency { return (Test-Path -LiteralPath (Join-Path (Get-AstraDataPath) 'nvidia-latency.json')) }

# ---------- Checagem completa ----------
function Get-AstraGameCheck {
    Write-AstraLog 'Checagem para jogos: lendo memória, monitores, placa de vídeo e latência...'
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpuNames = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.AdapterCompatibility)" })
    $r = @{
        Ram = (Get-AstraRamInfo)
        Displays = @(Get-AstraDisplays)
        Gpu = @(Get-AstraGpuLink)
        Msi = @(Get-AstraMsiDevices)
        Nvidia = [bool](@($gpuNames | Where-Object { $_ -match 'NVIDIA' }).Count)
        NvidiaApplied = (Test-AstraNvidiaLatency)
        Cpu = [string]$cpu.Name
        Bios = (Get-AstraBiosInfo)
        Pagefile = (Get-AstraPagefileInfo)
        Disk = (Get-AstraOptimizeInfo)
        Vbs = (Get-AstraVbsState)
        Net = $(try { $nt = Get-AstraNetGamingTweak; @{ Count = @($nt.registry).Count; On = ((@($nt.registry).Count -gt 0) -and (Test-AstraTweak -Tweak $nt)); Adapters = @($nt.Adapters) } } catch { $null })
        Audio = $(try { $at = Get-AstraAudioTweak; @{ Devices = @(Get-AstraAudioDevices); Pending = @($at.registry).Count } } catch { $null })
        GpuCount = @($gpuNames).Count
        Launchers = $(try { Get-AstraLauncherInfo } catch { $null })
        AntiCheat = $(try { Get-AstraAntiCheatState } catch { $null })
        InGame = $(try { Get-AstraInGameInfo } catch { $null })
        Board = $(try { $b = Get-CimInstance Win32_BaseBoard -ErrorAction Stop | Select-Object -First 1; "$($b.Manufacturer) $($b.Product)".Trim() } catch { '' })
    }
    Write-AstraLog 'Checagem para jogos concluída.' 'OK'
    return $r
}

# ---------------- Prioridade fixa por jogo (Image File Execution Options) ----------------
# O próprio Windows aplica a prioridade sempre que o .exe abre; o Astra não precisa ficar aberto.
function Get-AstraIfeoRoot { return 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options' }

function Get-AstraPriorityNames { return @{ 3 = 'Alta'; 6 = 'Acima do normal'; 2 = 'Normal'; 5 = 'Abaixo do normal'; 1 = 'Baixa' } }

function Get-AstraGamePriorities {
    $root = Get-AstraIfeoRoot
    $names = Get-AstraPriorityNames
    $out = @()
    $state = @{}
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    if (Test-Path -LiteralPath $sp) { try { (Get-Content -LiteralPath $sp -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $state[$_.Name.ToLower()] = $_.Value } } catch { } }
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $po = Join-Path $k.PSPath 'PerfOptions'
        $v = $null
        try { $v = (Get-ItemProperty -LiteralPath $po -ErrorAction Stop).CpuPriorityClass } catch { continue }
        if ($null -eq $v) { continue }
        $exe = $k.PSChildName
        $s = $state[$exe.ToLower()]
        $out += [pscustomobject]@{ Exe = $exe; Level = [int]$v; LevelName = $(if ($names.ContainsKey([int]$v)) { $names[[int]$v] } else { "Valor $v" }); Path = $(if ($s) { [string]$s.path } else { '' }); ByAstra = [bool]$s; Extras = [bool]($s -and $s.extras) }
    }
    return @($out | Sort-Object Exe)
}

function Save-AstraGamePriorityState {
    param([hashtable]$State)
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    $State | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $sp -Encoding UTF8
}

function Get-AstraGamePriorityState {
    $h = @{}
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    if (Test-Path -LiteralPath $sp) { try { (Get-Content -LiteralPath $sp -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $h[$_.Name] = @{ path = [string]$_.Value.path; hadKey = [bool]$_.Value.hadKey; hadPerf = [bool]$_.Value.hadPerf; prev = $_.Value.prev; extras = [bool]$_.Value.extras; gpuPrev = $_.Value.gpuPrev; fsoPrev = $_.Value.fsoPrev } } } catch { } }
    return $h
}

function Set-AstraGamePriority {
    param([string]$ExePath, [int]$Level = 3)
    $exe = [System.IO.Path]::GetFileName($ExePath)
    if (-not $exe -or $exe -notmatch '\.exe$') { throw 'Escolha um arquivo .exe.' }
    $protected = 'explorer.exe', 'svchost.exe', 'csrss.exe', 'winlogon.exe', 'lsass.exe', 'services.exe', 'dwm.exe', 'smss.exe', 'wininit.exe', 'powershell.exe', 'cmd.exe', 'conhost.exe', 'audiodg.exe'
    if ($protected -contains $exe.ToLower()) { throw "$exe é um programa do Windows e não deve ter a prioridade mudada." }
    $key = Join-Path (Get-AstraIfeoRoot) $exe
    $po = Join-Path $key 'PerfOptions'
    $st = Get-AstraGamePriorityState
    $id = $exe.ToLower()
    if (-not $st.ContainsKey($id)) {
        $prev = $null
        try { $prev = (Get-ItemProperty -LiteralPath $po -ErrorAction Stop).CpuPriorityClass } catch { }
        $st[$id] = @{ path = $ExePath; hadKey = (Test-Path -LiteralPath $key); hadPerf = (Test-Path -LiteralPath $po); prev = $prev }
    } else { $st[$id].path = $ExePath }
    if (-not (Test-Path -LiteralPath $po)) { [void](New-Item -Path $po -Force) }
    Set-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -Value $Level -Type DWord
    # GPU de alto desempenho e sem "otimizações de tela cheia" para este .exe (só quando há caminho completo)
    if ($ExePath -match '^[A-Za-z]:\\' -and -not $st[$id].extras) {
        $gp = Get-AstraRegValue -Path 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' -Name $ExePath
        $fo = Get-AstraRegValue -Path 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' -Name $ExePath
        $st[$id].gpuPrev = $(if ($gp.Exists) { [string]$gp.Value } else { $null })
        $st[$id].fsoPrev = $(if ($fo.Exists) { [string]$fo.Value } else { $null })
        Set-AstraRegValue -Path 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' -Name $ExePath -Type String -Value 'GpuPreference=2;'
        $flags = if ($fo.Exists -and [string]$fo.Value) { [string]$fo.Value } else { '~' }
        if ($flags -notmatch 'DISABLEDXMAXIMIZEDWINDOWEDMODE') { $flags = ($flags.Trim() + ' DISABLEDXMAXIMIZEDWINDOWEDMODE').Trim() }
        if (-not $flags.StartsWith('~')) { $flags = '~ ' + $flags }
        Set-AstraRegValue -Path 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' -Name $ExePath -Type String -Value $flags
        $st[$id].extras = $true
    }
    Save-AstraGamePriorityState $st
    Write-AstraLog "Prioridade $((Get-AstraPriorityNames)[$Level]) fixada para $exe. Vale a partir da próxima vez que o jogo abrir." 'OK'
}

function Remove-AstraGamePriority {
    param([string]$Exe)
    $key = Join-Path (Get-AstraIfeoRoot) $Exe
    $po = Join-Path $key 'PerfOptions'
    $st = Get-AstraGamePriorityState
    $id = $Exe.ToLower()
    $s = $st[$id]
    if ($s -and $null -ne $s.prev) {
        Set-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -Value ([int]$s.prev) -Type DWord
    } else {
        Remove-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue
        if ($s -and -not $s.hadPerf) {
            $left = @((Get-Item -LiteralPath $po -ErrorAction SilentlyContinue).Property)
            if ($left.Count -eq 0) { Remove-Item -LiteralPath $po -Force -ErrorAction SilentlyContinue }
        }
        if ($s -and -not $s.hadKey) {
            $k = Get-Item -LiteralPath $key -ErrorAction SilentlyContinue
            if ($k -and $k.SubKeyCount -eq 0 -and @($k.Property).Count -eq 0) { Remove-Item -LiteralPath $key -Force -ErrorAction SilentlyContinue }
        }
    }
    if ($s -and $s.extras -and $s.path) {
        foreach ($x in @(@('HKCU\Software\Microsoft\DirectX\UserGpuPreferences', $s.gpuPrev), @('HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers', $s.fsoPrev))) {
            if ($null -ne $x[1]) { Set-AstraRegValue -Path $x[0] -Name $s.path -Type String -Value ([string]$x[1]) } else { Remove-AstraRegValue -Path $x[0] -Name $s.path }
        }
    }
    if ($st.ContainsKey($id)) { $st.Remove($id); Save-AstraGamePriorityState $st }
    Write-AstraLog "Prioridade fixa removida de $Exe." 'OK'
}

function Get-AstraSteamCommon {
    $dirs = @()
    try {
        $sp = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath
        if ($sp) {
            $sp = $sp -replace '/', '\'
            $dirs += Join-Path $sp 'steamapps\common'
            $vdf = Join-Path $sp 'steamapps\libraryfolders.vdf'
            if (Test-Path -LiteralPath $vdf) {
                foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) { $dirs += Join-Path ($m.Groups[1].Value -replace '\\\\', '\') 'steamapps\common' }
            }
        }
    } catch { }
    $dirs += 'C:\Program Files\Epic Games', 'C:\Riot Games', 'C:\Program Files (x86)\Steam\steamapps\common'
    return @($dirs | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Unique)
}
# ===== src\core\Game2.ps1 =====
# Astra Cleaner Optimizations - v1.5: mais ajustes de jogo (rede, USB, áudio, BIOS, paginação, TRIM, drivers antigos)

# ---------------- Rede para jogos ----------------
function Get-AstraNetClassKey {
    param([string]$Guid)
    $root = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        if ($k.PSChildName -notmatch '^\d{4}$') { continue }
        try { if ((Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction Stop).NetCfgInstanceId -eq $Guid) { return "HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}\$($k.PSChildName)" } } catch { }
    }
    return $null
}

function Get-AstraNetGamingTweak {
    $reg = @(); $names = @()
    $off = '*InterruptModeration', '*EEE', 'EEELinkAdvertisement', 'AdvancedEEE', 'EnableGreenEthernet', 'GigaLite', 'PowerSavingMode', 'AutoPowerSaveModeEnabled', 'ULPMode', '*SelectiveSuspend', 'ReduceSpeedOnPowerDown', 'EnableConnectedPowerGating', 'EnablePME'
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })) {
        $g = [string]$a.InterfaceGuid
        $names += [string]$a.InterfaceDescription
        $ip = "HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$g"
        $reg += [pscustomobject]@{ path = $ip; name = 'TcpAckFrequency'; type = 'DWord'; value = 1 }
        $reg += [pscustomobject]@{ path = $ip; name = 'TCPNoDelay'; type = 'DWord'; value = 1 }
        $reg += [pscustomobject]@{ path = $ip; name = 'TcpDelAckTicks'; type = 'DWord'; value = 0 }
        $ck = Get-AstraNetClassKey $g
        if ($ck) {
            $reg += [pscustomobject]@{ path = $ck; name = 'PnPCapabilities'; type = 'DWord'; value = 24 }
            $props = @()
            try { $props = @((Get-Item -LiteralPath ("Registry::HKEY_LOCAL_MACHINE" + $ck.Substring(4))).Property) } catch { }
            foreach ($n in $off) { if ($props -contains $n) { $reg += [pscustomobject]@{ path = $ck; name = $n; type = 'String'; value = '0' } } }
        }
    }
    return [pscustomobject]@{ id = 'net-gaming'; name = 'Rede para jogos (Nagle, economia de energia e moderação de interrupção)'; category = 'Rede'; reboot = $true; registry = $reg; Adapters = $names }
}

# ---------------- Economia de energia do USB e PCIe ----------------
function Get-AstraPowerIndex {
    param([string]$Sub, [string]$Setting)
    $out = (& powercfg.exe /q SCHEME_CURRENT $Sub $Setting 2>$null) -join "`n"
    $m = [regex]::Matches($out, '0x([0-9a-fA-F]{8})\s*$', 'Multiline')
    if ($m.Count -lt 2) { return $null }
    return @{ AC = [Convert]::ToInt32($m[$m.Count - 2].Groups[1].Value, 16); DC = [Convert]::ToInt32($m[$m.Count - 1].Groups[1].Value, 16) }
}

function Set-AstraPowerIndex {
    param([string]$Sub, [string]$Setting, [int]$AC, [int]$DC)
    & powercfg.exe /setacvalueindex SCHEME_CURRENT $Sub $Setting $AC | Out-Null
    & powercfg.exe /setdcvalueindex SCHEME_CURRENT $Sub $Setting $DC | Out-Null
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
}


function Get-AstraUsbPowerState {
    $devs = @()
    try {
        foreach ($d in @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction Stop)) {
            if ([string]$d.InstanceName -match '^(USB|HID)\\') { $devs += [pscustomobject]@{ Instance = [string]$d.InstanceName; Enable = [bool]$d.Enable } }
        }
    } catch { }
    return [pscustomobject]@{
        Devices = $devs
        Usb = (Get-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226')
        Pcie = (Get-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5')
    }
}

function Set-AstraUsbPower {
    param([bool]$Off, $Saved = $null)
    $want = @{}
    if ($Saved) { foreach ($d in @($Saved.Devices)) { $want[[string]$d.Instance] = [bool]$d.Enable } }
    try {
        foreach ($d in @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction Stop)) {
            $n = [string]$d.InstanceName
            if ($n -notmatch '^(USB|HID)\\') { continue }
            $target = if ($Off) { $false } elseif ($want.ContainsKey($n)) { $want[$n] } else { continue }
            if ([bool]$d.Enable -ne $target) { try { Set-CimInstance -InputObject $d -Property @{ Enable = $target } -ErrorAction Stop } catch { } }
        }
    } catch { Write-AstraLog "  Energia dos dispositivos USB: $($_.Exception.Message)" 'AVISO' }
    if ($Off) {
        Set-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' 0 0
        Set-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5' 0 0
    } elseif ($Saved) {
        if ($Saved.Usb) { Set-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' ([int]$Saved.Usb.AC) ([int]$Saved.Usb.DC) }
        if ($Saved.Pcie) { Set-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5' ([int]$Saved.Pcie.AC) ([int]$Saved.Pcie.DC) }
    }
}

function Test-AstraUsbPowerOff {
    $s = Get-AstraUsbPowerState
    if ($s.Usb -and $s.Usb.AC -ne 0) { return $false }
    if ($s.Pcie -and $s.Pcie.AC -ne 0) { return $false }
    return $true
}

# ---------------- Áudio ----------------
function Get-AstraAudioDevices {
    $root = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'
    $out = @()
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $st = $null
        try { $st = (Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction Stop).DeviceState } catch { }
        if ($st -ne 1) { continue }
        $id = $k.PSChildName
        $pp = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\Properties"
        $fx = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\FxProperties"
        $name = ''
        try { $p = Get-ItemProperty -LiteralPath "$($k.PSPath)\Properties" -ErrorAction Stop; $name = "$($p.'{a45c254e-df1c-4efd-8020-67d146a850e0},2') ($($p.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'))" } catch { }
        $fmt = Get-AstraRegValue -Path $pp -Name '{f19f064d-082c-4e27-bc73-6882a1bb8e4c},0'
        $rate = 0; $bytes = $null
        if ($fmt.Exists -and $fmt.Value) {
            $bytes = [Convert]::FromBase64String([string]$fmt.Value)
            if ($bytes.Length -ge 24 -and $bytes[0] -eq 0x41) { $rate = [BitConverter]::ToInt32($bytes, 12) }
        }
        $enh = Get-AstraRegValue -Path $fx -Name '{1da5d803-d492-4edd-8c23-e0c0ffee7f0e},5'
        $hasFx = Test-Path -LiteralPath ("Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\FxProperties")
        $out += [pscustomobject]@{ Id = $id; Name = $name.Trim(' ()'); Rate = $rate; FormatB64 = $(if ($bytes) { [string]$fmt.Value } else { $null }); PropsPath = $pp; FxPath = $fx; HasFx = $hasFx; EnhOff = ($enh.Exists -and [int]$enh.Value -eq 1) }
    }
    return $out
}

function Get-AstraAudioTweak {
    $reg = @()
    foreach ($d in @(Get-AstraAudioDevices)) {
        if ($d.HasFx) { $reg += [pscustomobject]@{ path = $d.FxPath; name = '{1da5d803-d492-4edd-8c23-e0c0ffee7f0e},5'; type = 'DWord'; value = 1 } }
        if ($d.FormatB64 -and $d.Rate -gt 0 -and $d.Rate -ne 48000) {
            $b = [Convert]::FromBase64String($d.FormatB64)
            $align = [BitConverter]::ToInt16($b, 20)
            [BitConverter]::GetBytes([int32]48000).CopyTo($b, 12)
            [BitConverter]::GetBytes([int32](48000 * $align)).CopyTo($b, 16)
            $reg += [pscustomobject]@{ path = $d.PropsPath; name = '{f19f064d-082c-4e27-bc73-6882a1bb8e4c},0'; type = 'Binary'; value = [Convert]::ToBase64String($b) }
        }
    }
    return [pscustomobject]@{ id = 'audio-latency'; name = 'Áudio: sem aprimoramentos e em 48 kHz'; category = 'Jogos'; reboot = $false; registry = $reg }
}

function Invoke-AstraAudioTweak {
    $t = Get-AstraAudioTweak
    if (@($t.registry).Count -eq 0) { Write-AstraLog 'Áudio: nada para mudar.' 'OK'; return $true }
    $ok = Invoke-AstraTweak -Tweak $t
    Write-AstraLog 'Reiniciando o serviço de áudio para aplicar...'
    try { Restart-Service -Name Audiosrv -Force -ErrorAction Stop } catch { Write-AstraLog "  Não reiniciou o áudio: $($_.Exception.Message). Reinicie o PC." 'AVISO' }
    return $ok
}

# ---------------- BIOS ----------------
function Get-AstraBiosInfo {
    $b = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $m = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $date = $null
    try { $date = [datetime]$b.ReleaseDate } catch { }
    $man = [string]$m.Manufacturer; $prod = ([string]$m.Product).Trim()
    $q = [uri]::EscapeDataString("$prod BIOS download")
    $url = "https://www.google.com/search?q=$q"
    $slug = ($prod -replace '\s*\(.*?\)', '' -replace '\s+', '-').Trim('-')
    if ($man -match 'ASUS') { $url = "https://www.asus.com/supportonly/$([uri]::EscapeDataString(($prod -replace '\s*\(.*?\)', '')))/helpdesk_bios/" }
    elseif ($man -match 'Micro-Star|MSI') { $url = "https://www.msi.com/Motherboard/$slug/support#bios" }
    elseif ($man -match 'Gigabyte') { $url = "https://www.gigabyte.com/Motherboard/$slug/support#support-dl-bios" }
    elseif ($man -match 'ASRock') { $url = "https://www.asrock.com/mb/$(if ((Get-CimInstance Win32_Processor | Select-Object -First 1).Manufacturer -match 'AMD') { 'AMD' } else { 'Intel' })/$([uri]::EscapeDataString($prod))/index.asp#BIOS" }
    $age = if ($date) { [int](((Get-Date) - $date).TotalDays / 30.4) } else { -1 }
    return [pscustomobject]@{ Version = [string]$b.SMBIOSBIOSVersion; Date = $date; AgeMonths = $age; Board = "$man $prod".Trim(); Url = $url }
}

# ---------------- Arquivo de paginação ----------------
function Get-AstraDriveMedia {
    $out = @{}
    foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' })) {
        $l = "$($v.DriveLetter):"
        $media = 'Desconhecido'; $rank = 1
        try {
            $disk = Get-Partition -DriveLetter $v.DriveLetter -ErrorAction Stop | Get-Disk -ErrorAction Stop
            $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$disk.Number } | Select-Object -First 1
            if ($pd) {
                if ([string]$pd.BusType -eq 'NVMe') { $media = 'SSD NVMe'; $rank = 4 }
                elseif ([string]$pd.MediaType -eq 'SSD') { $media = 'SSD'; $rank = 3 }
                elseif ([string]$pd.MediaType -eq 'HDD') { $media = 'HD'; $rank = 0 }
            }
        } catch { }
        $out[$l] = [pscustomobject]@{ Drive = $l; Media = $media; Rank = $rank; FreeGb = [math]::Round($v.SizeRemaining / 1GB, 1) }
    }
    return $out
}

function Get-AstraPagefileInfo {
    $mm = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    $pf = @((Get-AstraRegValue -Path $mm -Name 'PagingFiles').Value | Where-Object { $_ })
    $media = Get-AstraDriveMedia
    $auto = ($pf -join ' ') -match '^\?:'
    $drives = @()
    foreach ($e in $pf) { if ($e -match '^([A-Za-z]:)') { $drives += $Matches[1].ToUpper() } }
    if ($auto) { $drives = @($env:SystemDrive.ToUpper()) }
    $best = $media.Values | Where-Object { $_.FreeGb -ge 20 } | Sort-Object @{ e = { $_.Rank }; Descending = $true }, @{ e = { if ($_.Drive -eq $env:SystemDrive.ToUpper()) { 0 } else { 1 } } } | Select-Object -First 1
    $curRank = ($drives | ForEach-Object { if ($media.ContainsKey($_)) { $media[$_].Rank } else { 1 } } | Measure-Object -Maximum).Maximum
    $status = if ($pf.Count -eq 0) { 'off' } elseif ($best -and $curRank -lt $best.Rank) { 'slow' } else { 'ok' }
    return [pscustomobject]@{ Entries = $pf; Auto = $auto; Drives = $drives; Media = @($drives | ForEach-Object { if ($media.ContainsKey($_)) { "$_ $($media[$_].Media)" } else { $_ } }); Best = $(if ($best) { $best.Drive } else { $env:SystemDrive }); BestMedia = $(if ($best) { $best.Media } else { '' }); Status = $status }
}

function Get-AstraPagefileTweak {
    param([string]$Drive)
    return [pscustomobject]@{ id = 'pagefile-ssd'; name = "Arquivo de paginação no $Drive (tamanho gerenciado pelo Windows)"; category = 'Desempenho'; reboot = $true
        registry = @([pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'; name = 'PagingFiles'; type = 'MultiString'; value = @("$Drive\pagefile.sys 0 0") }) }
}

# ---------------- TRIM e otimização de discos ----------------
function Get-AstraOptimizeInfo {
    $trim = $null
    try { $o = (& fsutil.exe behavior query DisableDeleteNotify 2>$null) -join ' '; if ($o -match 'NTFS\s+DisableDeleteNotify\s*=\s*(\d)') { $trim = ($Matches[1] -eq '0') } } catch { }
    $task = Get-AstraTaskState -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag'
    $media = Get-AstraDriveMedia
    $unknown = @($media.Values | Where-Object { $_.Media -eq 'Desconhecido' } | ForEach-Object { $_.Drive })
    return [pscustomobject]@{ Trim = $trim; Task = $task; TaskOn = ($task -and $task -ne 'Disabled'); Drives = @($media.Values | Sort-Object Drive | ForEach-Object { "$($_.Drive) $($_.Media)" }); Unknown = $unknown; Ssd = @($media.Values | Where-Object { $_.Rank -ge 3 } | ForEach-Object { $_.Drive }) }
}

function Repair-AstraOptimize {
    $i = Get-AstraOptimizeInfo
    if ($i.Trim -ne $true) { Enable-AstraTrim }
    if (-not $i.TaskOn) { try { Enable-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -ErrorAction Stop | Out-Null; Write-AstraLog 'Otimização semanal de discos religada (o Windows faz TRIM no SSD e desfragmenta só o HD).' 'OK' } catch { Write-AstraLog "Agendamento de otimização: $($_.Exception.Message)" 'ERRO' } }
    foreach ($d in @($i.Ssd)) {
        Write-AstraLog "Enviando TRIM para o SSD $d..."
        try { Optimize-Volume -DriveLetter $d.TrimEnd(':') -ReTrim -ErrorAction Stop; Write-AstraLog "TRIM concluído em $d." 'OK' } catch { Write-AstraLog "  $d`: $($_.Exception.Message)" 'AVISO' }
    }
    return $true
}

# ---------------- Drivers antigos ----------------
function Get-AstraOldDrivers {
    Write-AstraLog 'Drivers: listando os drivers guardados no Windows (pode levar até 1 minuto)...'
    $all = @(Get-WindowsDriver -Online -ErrorAction Stop)
    $groups = $all | Group-Object { "$([IO.Path]::GetFileName([string]$_.OriginalFileName).ToLower())|$([string]$_.ProviderName)" }
    $old = @()
    foreach ($g in $groups) {
        if ($g.Count -lt 2) { continue }
        $sorted = @($g.Group | Sort-Object @{ e = { try { [version]$_.Version } catch { [version]'0.0' } }; Descending = $true }, @{ e = { $_.Date }; Descending = $true })
        foreach ($d in $sorted[1..($sorted.Count - 1)]) {
            $folder = Split-Path -Parent ([string]$d.OriginalFileName)
            $size = 0
            try { $size = (Get-ChildItem -LiteralPath $folder -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum } catch { }
            $old += [pscustomobject]@{ Inf = [string]$d.Driver; Original = [IO.Path]::GetFileName([string]$d.OriginalFileName); Provider = [string]$d.ProviderName; Class = [string]$d.ClassName; Version = [string]$d.Version; Date = $(try { ([datetime]$d.Date).ToString('dd/MM/yyyy') } catch { '' }); Newest = [string]$sorted[0].Version; Bytes = [int64]$size }
        }
    }
    Write-AstraLog "Drivers: $($old.Count) versão(ões) antiga(s) encontrada(s)." 'OK'
    return @($old | Sort-Object Bytes -Descending)
}

function Remove-AstraOldDrivers {
    param([string[]]$Infs)
    $ok = 0; $busy = 0
    foreach ($i in $Infs) {
        if ($i -notmatch '^oem\d+\.inf$') { continue }
        $out = (& pnputil.exe /delete-driver $i 2>&1) -join ' '
        if ($LASTEXITCODE -eq 0) { $ok++; Write-AstraLog "  Removido: $i" 'OK' } else { $busy++; Write-AstraLog "  $i não foi removido (em uso por algum dispositivo): $out" 'AVISO' }
    }
    Write-AstraLog "Drivers antigos: $ok removido(s), $busy em uso (mantidos)." 'OK'
    return @{ Ok = $ok; Busy = $busy }
}

# ---------------- Segurança x desempenho (VBS) ----------------
function Get-AstraVbsState {
    try {
        $g = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
        return [pscustomobject]@{ Vbs = ([int]$g.VirtualizationBasedSecurityStatus -eq 2); Hvci = (@($g.SecurityServicesRunning) -contains 2) }
    } catch { return [pscustomobject]@{ Vbs = $false; Hvci = $false } }
}

# ---------------- Ações da página de jogos ----------------
function Invoke-AstraGameAction {
    param([string]$Kind, [string]$Arg = '')
    switch ($Kind) {
        'net' { $t = Get-AstraNetGamingTweak; if (@($t.registry).Count) { [void](Invoke-AstraTweak -Tweak $t) } else { Write-AstraLog 'Nenhuma placa de rede conectada encontrada.' 'AVISO' } }
        'audio' { [void](Invoke-AstraAudioTweak) }
        'pagefile' { [void](Invoke-AstraTweak -Tweak (Get-AstraPagefileTweak -Drive $Arg)) }
        'disk' { [void](Repair-AstraOptimize) }
        'shaders' { $t = Get-AstraCleanupTargets | Where-Object { $_.Id -eq 'shaders' } | Select-Object -First 1; if ($t) { $f = Invoke-AstraCleanupTarget -Target $t; Write-AstraLog "Cache de shaders limpo: $(Format-AstraSize ([int64]$f)) liberados." 'OK' } }
    }
    return (Get-AstraGameCheck)
}
# ===== src\core\Game3.ps1 =====
# Astra Cleaner Optimizations - v1.6: Discord/Steam, dispositivos sem uso, configs dentro dos jogos e "tudo pronto para jogar"

# ---------------- Discord e Steam ----------------
function Get-AstraDiscordSettingsFiles {
    return @('discord', 'discordptb', 'discordcanary' | ForEach-Object { Join-Path $env:APPDATA "$_\settings.json" } | Where-Object { Test-Path -LiteralPath $_ })
}

function Get-AstraLauncherInfo {
    $files = @(Get-AstraDiscordSettingsFiles)
    $hw = $null
    foreach ($f in $files) {
        try { $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json; $v = $j.enableHardwareAcceleration; $hw = if ($null -eq $v) { $true } else { [bool]$v }; break } catch { }
    }
    $steam = $null
    try { $steam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamExe } catch { }
    return [pscustomobject]@{ Discord = ($files.Count -gt 0); DiscordHw = $hw; Steam = [bool]$steam }
}

function Set-AstraDiscordHw {
    param([bool]$Enabled)
    $procs = @(Get-Process -Name 'Discord', 'DiscordPTB', 'DiscordCanary' -ErrorAction SilentlyContinue)
    if ($procs.Count) { Write-AstraLog 'Fechando o Discord para mudar a configuração (ele salva por cima se estiver aberto)...'; $procs | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2 }
    $n = 0
    foreach ($f in @(Get-AstraDiscordSettingsFiles)) {
        try {
            $bak = Join-Path (Get-AstraDataPath) ("discord-" + (Split-Path -Leaf (Split-Path -Parent $f)) + '-settings.bak.json')
            if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $f -Destination $bak -Force }
            $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($j.PSObject.Properties['enableHardwareAcceleration']) { $j.enableHardwareAcceleration = $Enabled } else { $j | Add-Member -NotePropertyName 'enableHardwareAcceleration' -NotePropertyValue $Enabled }
            [IO.File]::WriteAllText($f, ($j | ConvertTo-Json -Depth 30), (New-Object Text.UTF8Encoding($false)))
            $n++
        } catch { Write-AstraLog "  Discord ($f): $($_.Exception.Message)" 'ERRO' }
    }
    Write-AstraLog "Discord: aceleração de hardware $(if ($Enabled) { 'religada' } else { 'desligada' }) ($n instalação(ões)). Abra o Discord de novo." 'OK'
    return ($n -gt 0)
}

# ---------------- Dispositivos sem uso ----------------
function Get-AstraDisabledDevicesPath { return (Join-Path (Get-AstraDataPath) 'disabled-devices.json') }

function Get-AstraDisabledByAstra {
    $p = Get-AstraDisabledDevicesPath
    if (-not (Test-Path -LiteralPath $p)) { return @() }
    try { return @(Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_ }) } catch { return @() }
}

function Get-AstraIdleDevices {
    $out = @()
    $upNet = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object { [string]$_.PnPDeviceID })
    foreach ($d in @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'OK' })) {
        $n = [string]$d.FriendlyName; $c = [string]$d.Class; $id = [string]$d.InstanceId
        $why = $null; $rec = $false
        if ($c -eq 'MEDIA' -and $n -match 'NVIDIA High Definition Audio|AMD High Definition Audio|Intel\(R\) Display Audio|HD Audio Driver for Display') { $why = 'Som pela saída HDMI/DisplayPort da placa de vídeo. Só desligue se o som NÃO sai pelos alto-falantes do monitor ou da TV.' }
        elseif ($n -match 'NVIDIA Virtual Audio Device|Steam Streaming (Microphone|Speakers)') { $why = 'Áudio virtual do ShadowPlay/Steam Remote Play. Só é usado para gravar ou transmitir.'; $rec = $true }
        elseif ($c -eq 'Ports' -and $n -match '\(COM\d+\)|\(LPT\d+\)') { $why = 'Porta serial/paralela antiga. Quase nenhum PC atual usa.'; $rec = $true }
        elseif ($n -match 'Microsoft Kernel Debug Network Adapter|Wi-Fi Direct Virtual Adapter') { $why = 'Adaptador de rede virtual que fica parado.'; $rec = $true }
        elseif ($c -eq 'Net' -and $id -match '^(PCI|USB)\\' -and $upNet -notcontains $id -and $n -notmatch 'Bluetooth|Virtual|VPN|TAP|Hyper-V') { $why = 'Placa de rede que não está conectada agora (ex.: Wi-Fi quando você usa cabo). Desligue só se não usa.' }
        elseif ($n -match 'Remote Desktop Device Redirector') { $why = 'Usado só por Área de Trabalho Remota.' }
        if ($why) { $out += [pscustomobject]@{ InstanceId = $id; Name = $n; Class = $c; Why = $why; Rec = $rec } }
    }
    return $out
}

function Disable-AstraDevices {
    param([string[]]$Ids)
    $saved = @(Get-AstraDisabledByAstra)
    $ok = 0
    foreach ($i in $Ids) {
        $d = Get-PnpDevice -InstanceId $i -ErrorAction SilentlyContinue
        if (-not $d) { continue }
        try { Disable-PnpDevice -InstanceId $i -Confirm:$false -ErrorAction Stop; $ok++; $saved += [pscustomobject]@{ InstanceId = $i; Name = [string]$d.FriendlyName }; Write-AstraLog "  Desligado: $($d.FriendlyName)" 'OK' } catch { Write-AstraLog "  $($d.FriendlyName): $($_.Exception.Message)" 'ERRO' }
    }
    $saved = @($saved | Sort-Object InstanceId -Unique)
    [IO.File]::WriteAllText((Get-AstraDisabledDevicesPath), (ConvertTo-Json -InputObject @($saved) -Depth 4), (New-Object Text.UTF8Encoding($false)))
    return @{ Ok = $ok }
}

function Enable-AstraDevices {
    $saved = @(Get-AstraDisabledByAstra)
    $ok = 0
    foreach ($s in $saved) { try { Enable-PnpDevice -InstanceId $s.InstanceId -Confirm:$false -ErrorAction Stop; $ok++; Write-AstraLog "  Religado: $($s.Name)" 'OK' } catch { Write-AstraLog "  $($s.Name): $($_.Exception.Message)" 'AVISO' } }
    Remove-Item -LiteralPath (Get-AstraDisabledDevicesPath) -Force -ErrorAction SilentlyContinue
    return @{ Ok = $ok }
}

# ---------------- Configurações dentro dos jogos ----------------
function Get-AstraFortniteIni { return (Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini') }

function Get-AstraInGameInfo {
    $steam = @(Get-AstraSteamCommon)
    $cs2 = $steam | ForEach-Object { Join-Path $_ 'Counter-Strike Global Offensive\game\bin\win64\cs2.exe' } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $fn = Get-AstraFortniteIni
    $fnPerf = $false
    if (Test-Path -LiteralPath $fn) { $t = Get-Content -LiteralPath $fn -Raw -ErrorAction SilentlyContinue; $fnPerf = $t -match '(?m)^PreferredFeatureLevel=es31' }
    $riot = @('C:\Riot Games', 'D:\Riot Games', 'E:\Riot Games')
    return [pscustomobject]@{
        Cs2 = [bool]$cs2
        Fortnite = (Test-Path -LiteralPath $fn); FortnitePerf = $fnPerf; FortniteBackup = (Test-Path -LiteralPath (Join-Path (Get-AstraDataPath) 'fortnite-GameUserSettings.bak.ini'))
        Valorant = [bool](($riot | ForEach-Object { Join-Path $_ 'VALORANT' } | Where-Object { Test-Path -LiteralPath $_ }) -or (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'VALORANT')))
        Lol = [bool]($riot | ForEach-Object { Join-Path $_ 'League of Legends' } | Where-Object { Test-Path -LiteralPath $_ })
    }
}

function Set-AstraIniValue {
    param([string[]]$Lines, [string]$Section, [string]$Key, [string]$Value)
    $list = New-Object System.Collections.Generic.List[string]
    $Lines | ForEach-Object { $list.Add($_) }
    $sec = -1
    for ($i = 0; $i -lt $list.Count; $i++) { if ($list[$i].Trim() -eq "[$Section]") { $sec = $i; break } }
    if ($sec -lt 0) { if ($list.Count -and $list[$list.Count - 1].Trim()) { $list.Add('') }; $list.Add("[$Section]"); $list.Add("$Key=$Value"); return $list.ToArray() }
    $end = $list.Count
    for ($i = $sec + 1; $i -lt $list.Count; $i++) { if ($list[$i].TrimStart().StartsWith('[')) { $end = $i; break } }
    for ($i = $sec + 1; $i -lt $end; $i++) { if ($list[$i] -match "^\s*$([regex]::Escape($Key))\s*=") { $list[$i] = "$Key=$Value"; return $list.ToArray() } }
    $list.Insert($end, "$Key=$Value")
    return $list.ToArray()
}

function Set-AstraFortnitePerf {
    param([switch]$Restore)
    if (Get-Process -Name 'FortniteClient-Win64-Shipping' -ErrorAction SilentlyContinue) { throw 'Feche o Fortnite antes.' }
    $ini = Get-AstraFortniteIni
    $bak = Join-Path (Get-AstraDataPath) 'fortnite-GameUserSettings.bak.ini'
    if ($Restore) {
        if (-not (Test-Path -LiteralPath $bak)) { throw 'Não há backup do Fortnite.' }
        Copy-Item -LiteralPath $bak -Destination $ini -Force; Remove-Item -LiteralPath $bak -Force
        Write-AstraLog 'Fortnite: configurações originais restauradas.' 'OK'; return $true
    }
    if (-not (Test-Path -LiteralPath $ini)) { throw 'Abra o Fortnite uma vez antes, para ele criar o arquivo de configuração.' }
    if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $ini -Destination $bak -Force }
    $lines = @(Get-Content -LiteralPath $ini -Encoding UTF8)
    $lines = Set-AstraIniValue $lines 'D3DRHIPreference' 'PreferredRHI' 'dx11'
    $lines = Set-AstraIniValue $lines 'D3DRHIPreference' 'PreferredFeatureLevel' 'es31'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bUseVSync' 'False'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bMotionBlur' 'False'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bShowGrass' 'False'
    [IO.File]::WriteAllLines($ini, $lines, (New-Object Text.UTF8Encoding($false)))
    Write-AstraLog 'Fortnite: modo Desempenho ligado, V-Sync, desfoque de movimento e grama desligados. Backup salvo.' 'OK'
    return $true
}

# ---------------- Deixar tudo pronto para jogar ----------------
function Invoke-AstraGameAll {
    param([string[]]$Ids, [bool]$Net, [bool]$Audio, [bool]$Disk, [string]$Pagefile, [bool]$Nvidia, [object[]]$Msi, [object[]]$Hz)
    $done = New-Object System.Collections.Generic.List[string]
    Write-AstraLog 'Tudo pronto para jogar: criando ponto de restauração...'
    [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do Tudo pronto para jogar')
    foreach ($h in @($Hz | Where-Object { $_ })) { try { [void](Set-AstraDisplayHz -Device $h.Device -Hz ([int]$h.MaxHz)); $done.Add("Monitor em $($h.MaxHz) Hz") } catch { } }
    $n = 0
    foreach ($id in @($Ids | Where-Object { $_ })) {
        $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($t) { try { if (Invoke-AstraTweak -Tweak $t) { $n++ } } catch { Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' } }
    }
    if ($n) { $done.Add("$n ajuste(s) do Windows para jogos") }
    if ($Net) { try { if (Invoke-AstraTweak -Tweak (Get-AstraNetGamingTweak)) { $done.Add('Rede para jogos') } } catch { } }
    if ($Audio) { try { if (Invoke-AstraAudioTweak) { $done.Add('Áudio em 48 kHz e sem aprimoramentos') } } catch { } }
    if ($Disk) { try { [void](Repair-AstraOptimize); $done.Add('TRIM e otimização de discos') } catch { } }
    if ($Pagefile) { try { if (Invoke-AstraTweak -Tweak (Get-AstraPagefileTweak -Drive $Pagefile)) { $done.Add("Arquivo de paginação no $Pagefile") } } catch { } }
    if ($Nvidia) { try { [void](Set-AstraNvidiaLatency); $done.Add('Perfil NVIDIA de baixa latência') } catch { Write-AstraLog "NVIDIA: $($_.Exception.Message)" 'ERRO' } }
    if (@($Msi | Where-Object { $_ }).Count) { $m = Enable-AstraMsi -Devices @($Msi | Where-Object { $_ }); if ($m.Ok) { $done.Add("Modo MSI em $($m.Ok) dispositivo(s)") } }
    # Faxina final: temporários (programas e Windows) e RAM em espera
    $freed = [int64]0
    foreach ($c in @(Get-AstraCleanupTargets | Where-Object { $_.Id -in 'user-temp', 'win-temp' })) {
        try { $freed += [int64](Invoke-AstraCleanupTarget -Target $c) } catch { }
    }
    if ($freed -gt 0) { Add-AstraFreed -Bytes $freed; $done.Add("Temporários limpos ($(Format-AstraSize $freed))") }
    try { $r = Clear-AstraStandbyMemory; $done.Add("RAM em espera liberada ($(Format-AstraSize $r.Freed))") } catch { }
    Write-AstraLog "Tudo pronto para jogar: $($done.Count) grupo(s) aplicado(s)." 'OK'
    return @{ Done = $done.ToArray(); Check = (Get-AstraGameCheck) }
}

# ---------------- Modo compatível com anti-cheat ----------------
# Vanguard (Valorant/LoL) e FACEIT podem exigir TPM 2.0, Secure Boot, VBS/Integridade de memória e IOMMU.
function Get-AstraAntiCheatMode {
    $p = Join-Path (Get-AstraDataPath) 'anticheat.json'
    if (-not (Test-Path -LiteralPath $p)) { return $false }
    try { return [bool](Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json).on } catch { return $false }
}

function Set-AstraAntiCheatMode {
    param([bool]$On)
    (@{ on = $On } | ConvertTo-Json) | Set-Content -LiteralPath (Join-Path (Get-AstraDataPath) 'anticheat.json') -Encoding UTF8
}

function Get-AstraAntiCheatState {
    $tpm = $null
    try { $t = Get-Tpm -ErrorAction Stop; $tpm = [bool]($t.TpmPresent -and $t.TpmReady) } catch {
        try { $w = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop; $tpm = [bool]$w.IsEnabled_InitialValue } catch { }
    }
    $tpmVer = ''
    try { $w = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop; $tpmVer = ([string]$w.SpecVersion -split ',')[0].Trim() } catch { }
    $sb = $null
    try { $sb = [bool](Confirm-SecureBootUEFI -ErrorAction Stop) } catch { $sb = $null }
    $vbs = $false; $hvci = $false; $dma = $false
    try {
        $g = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
        $vbs = ([int]$g.VirtualizationBasedSecurityStatus -eq 2)
        $hvci = (@($g.SecurityServicesRunning) -contains 2)
        $dma = (@($g.AvailableSecurityProperties) -contains 3)
    } catch { }
    $virt = $null
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        if ($cs.HypervisorPresent) { $virt = $true } else { $virt = [bool](Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).VirtualizationFirmwareEnabled }
    } catch { }
    $applied = @((Get-AstraState).applied | Where-Object { $_.id -in @($AstraTweaks | Where-Object { $_.anticheat } | ForEach-Object { $_.id }) } | ForEach-Object { $_.id })
    $os = [Environment]::OSVersion.Version
    return [pscustomobject]@{ On = (Get-AstraAntiCheatMode); Tpm = $tpm; TpmVer = $tpmVer; SecureBoot = $sb; Virt = $virt; Vbs = $vbs; Hvci = $hvci; Iommu = $dma; Conflicts = $applied; Win11 = ($os.Build -ge 22000) }
}

# Ligar a Integridade de Memória (HVCI) pelo Astra, com desfazer no histórico
function Get-AstraHvciTweak {
    return [pscustomobject]@{ id = 'compat-hvci'; name = 'Ligar a Integridade de Memória (VBS/HVCI) para anti-cheat'; category = 'Cuidado'; reboot = $true; registry = @(
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'; name = 'EnableVirtualizationBasedSecurity'; type = 'DWord'; value = 1 }
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'; name = 'RequirePlatformSecurityFeatures'; type = 'DWord'; value = 1 }
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; name = 'Enabled'; type = 'DWord'; value = 1 }
        ) }
}

function Set-AstraHvci {
    param([bool]$On)
    $applied = @((Get-AstraState).applied | ForEach-Object { $_.id })
    if ($On) {
        if ($applied -contains 'vbs-off') { Write-AstraLog 'Desfazendo o "Desativar Integridade de Memória" aplicado antes...'; [void](Undo-AstraTweak -Id 'vbs-off') }
        else { [void](Invoke-AstraTweak -Tweak (Get-AstraHvciTweak)) }
        Write-AstraLog 'Integridade de Memória vai ligar depois de reiniciar o PC.' 'OK'
    } else {
        if ($applied -contains 'compat-hvci') { [void](Undo-AstraTweak -Id 'compat-hvci') }
        else { $t = $AstraTweaks | Where-Object { $_.id -eq 'vbs-off' } | Select-Object -First 1; if ($t) { [void](Invoke-AstraTweak -Tweak $t) } }
        Write-AstraLog 'Integridade de Memória vai desligar depois de reiniciar o PC.' 'OK'
    }
    return (Get-AstraAntiCheatState)
}
# ===== src\core\Fixs.ps1 =====
# Astra Cleaner Optimizations - FIXS: consertos prontos para jogos específicos
# Minecraft Bedrock (Minecraft for Windows): desde a versão 1.21.120 ele é um jogo GDK (pasta C:\XboxGames)
# e depende de vários apps e serviços da Microsoft. Aqui o Astra verifica cada um e conserta o que estiver faltando.
# Todas as funções têm "Astra" no nome para ficarem disponíveis nos runspaces de trabalho.

# Apps da Microsoft que o Minecraft usa. Need: req = sem ele não abre/não entra na conta; rec = recomendado; opt = opcional
function Get-AstraBedrockPackages {
    return @(
        @{ Name = 'Microsoft.WindowsStore'; Title = 'Microsoft Store'; StoreId = ''; Need = 'req'; What = 'Baixa, atualiza e confere a licença do Minecraft.' }
        @{ Name = 'Microsoft.DesktopAppInstaller'; Title = 'Instalador de Aplicativos (winget)'; StoreId = '9NBLGGH4NNS1'; Need = 'req'; What = 'Usado pelo Astra para instalar o que estiver faltando.' }
        @{ Name = 'Microsoft.GamingServices'; Title = 'Gaming Services'; StoreId = '9MWPM2CQNLHN'; Need = 'req'; What = 'Base de todo jogo da Microsoft no PC. Sem ele o Minecraft não instala, não atualiza ou dá "falta um componente necessário". O Astra instala e repara com a ferramenta oficial da Xbox, sem precisar da Microsoft Store.' }
        @{ Name = 'Microsoft.XboxIdentityProvider'; Title = 'Xbox Identity Provider'; StoreId = '9WZDNCRD1HKW'; Need = 'req'; What = 'Faz o login da conta Microsoft/Xbox dentro do jogo (Realms, servidores, amigos e Marketplace).' }
        @{ Name = 'Microsoft.Xbox.TCUI'; Title = 'Xbox TCUI'; StoreId = '9NKNC0LD5NN6'; Need = 'rec'; What = 'Telas de perfil, amigos e convites da Xbox dentro do jogo.' }
        @{ Name = 'Microsoft.GamingApp'; Title = 'App Xbox'; StoreId = '9MV0B5HZVK9Z'; Need = 'opt'; What = 'Opcional: o Minecraft não depende do app Xbox, só do Gaming Services. Ele serve apenas como outro jeito de instalar o jogo.' }
        @{ Name = 'Microsoft.4297127D64EC6'; Title = 'Minecraft Launcher'; StoreId = '9PGW18NPBZV5'; Need = 'opt'; What = 'Launcher oficial (Java e Bedrock). Opcional: o Bedrock também abre pelo menu Iniciar.' }
    )
}

# Serviços do Windows. Want = como devem iniciar (padrão do Windows)
function Get-AstraBedrockServices {
    return @(
        @{ Name = 'GamingServices'; Title = 'Gaming Services'; Want = 'Automatic'; Need = 'req'; Pkg = $true }
        @{ Name = 'GamingServicesNet'; Title = 'Gaming Services (rede)'; Want = 'Automatic'; Need = 'req'; Pkg = $true }
        @{ Name = 'XblAuthManager'; Title = 'Autenticação Xbox Live'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'XblGameSave'; Title = 'Salvamento de jogos Xbox Live'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'XboxNetApiSvc'; Title = 'Rede Xbox Live (multiplayer)'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'XboxGipSvc'; Title = 'Acessórios Xbox (controles)'; Want = 'Manual'; Need = 'opt' }
        @{ Name = 'GameInputSvc'; Title = 'GameInput (teclado, mouse e controle)'; Want = 'Manual'; Need = 'rec'; Pkg = $true }
        @{ Name = 'wlidsvc'; Title = 'Assistente de entrada da conta Microsoft'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'TokenBroker'; Title = 'Gerenciador de contas da Web'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'InstallService'; Title = 'Instalação da Microsoft Store'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'ClipSVC'; Title = 'Licenças da Store (ClipSVC)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'LicenseManager'; Title = 'Gerenciador de licenças'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'AppXSvc'; Title = 'Implantação de apps (AppX)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'StorSvc'; Title = 'Armazenamento (onde os jogos são instalados)'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'wuauserv'; Title = 'Windows Update (a Store depende dele)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'BITS'; Title = 'Transferência em segundo plano (BITS)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'DoSvc'; Title = 'Otimização de Entrega (downloads da Store)'; Want = 'AutomaticDelayed'; Need = 'req' }
        @{ Name = 'mpssvc'; Title = 'Firewall do Windows (serviço)'; Want = 'Automatic'; Need = 'req' }
        @{ Name = 'iphlpsvc'; Title = 'Auxiliar IP (conexão do multiplayer)'; Want = 'Automatic'; Need = 'opt' }
        @{ Name = 'W32Time'; Title = 'Horário do Windows'; Want = 'Manual'; Need = 'rec' }
    )
}

# Políticas que bloqueiam a Store, o Windows Update ou a conta Microsoft
function Get-AstraBedrockPolicies {
    return @(
        @{ Id = 'RemoveWindowsStore'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore'; Name = 'RemoveWindowsStore'; Bad = @(1); Title = 'Microsoft Store bloqueada por política' }
        @{ Id = 'DisableStoreApps'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore'; Name = 'DisableStoreApps'; Bad = @(1); Title = 'Apps da Store desativados por política' }
        @{ Id = 'NoWUInternet'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'DoNotConnectToWindowsUpdateInternetLocations'; Bad = @(1); Title = 'Store sem acesso aos servidores de download' }
        @{ Id = 'DisableWUAccess'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'DisableWindowsUpdateAccess'; Bad = @(1); Title = 'Windows Update bloqueado por política' }
        @{ Id = 'DOBypass'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Bad = @(100); Title = 'Otimização de Entrega em modo "Bypass"' }
        @{ Id = 'MsaDisabled'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\MicrosoftAccount'; Name = 'DisableUserAuth'; Bad = @(1); Title = 'Login com conta Microsoft desativado' }
        @{ Id = 'NoConnectedUser'; Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'NoConnectedUser'; Bad = @(3); Title = 'Contas Microsoft bloqueadas no Windows' }
    )
}

function Get-AstraBedrockHostsPattern {
    return '(^|\.)(xboxlive\.com|xbox\.com|live\.com|live\.net|microsoftonline\.com|minecraft\.net|minecraftservices\.com|minecraft-services\.net|mojang\.com|playfab\.com|playfabapi\.com|storeedgefd\.dsx\.mp\.microsoft\.com|displaycatalog\.mp\.microsoft\.com|licensing\.mp\.microsoft\.com|delivery\.mp\.microsoft\.com|xsts\.auth\.xboxlive\.com|gamepass\.com)$'
}

function Get-AstraBedrockHostsLines {
    $file = Join-Path $env:windir 'System32\drivers\etc\hosts'
    $hits = @()
    if (-not (Test-Path -LiteralPath $file)) { return $hits }
    $pat = Get-AstraBedrockHostsPattern
    foreach ($l in @(Get-Content -LiteralPath $file -ErrorAction SilentlyContinue)) {
        $t = ([string]$l).Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        $parts = @(($t -split '#')[0].Trim() -split '\s+' | Where-Object { $_ })
        if ($parts.Count -lt 2) { continue }
        foreach ($h in $parts[1..($parts.Count - 1)]) { if ($h -match $pat) { $hits += $h } }
    }
    return @($hits | Select-Object -Unique)
}

function Get-AstraBedrockAppx {
    param([string]$Name)
    $p = $null
    try { $p = @(Get-AppxPackage -Name $Name -ErrorAction Stop) } catch { }
    if (-not $p) { try { $p = @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction Stop) } catch { } }
    return @($p | Where-Object { $_ } | Sort-Object Version -Descending) | Select-Object -First 1
}

# Diferença do relógio do PC para o time.windows.com, em segundos (null se não deu para medir)
function Get-AstraClockOffset {
    try {
        $out = @(& w32tm.exe /stripchart /computer:time.windows.com /dataonly /samples:1 2>&1 | ForEach-Object { [string]$_ })
        foreach ($l in $out) {
            if ($l -match ',\s*([+-]?\d+[\.,]\d+)s') { return [math]::Abs([double]($Matches[1] -replace ',', '.')) }
        }
    } catch { }
    return $null
}

function Find-AstraMinecraftBedrock {
    $pkg = $null
    foreach ($n in 'Microsoft.MinecraftUWP', 'Microsoft.MinecraftWindowsBeta') { if (-not $pkg) { $pkg = Get-AstraBedrockAppx $n } }
    $dirs = @()
    foreach ($d in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
        foreach ($sub in 'XboxGames\Minecraft for Windows', 'XboxGames\Minecraft Preview for Windows') {
            $p = Join-Path $d.Root $sub
            if (Test-Path -LiteralPath $p) { $dirs += $p }
        }
    }
    $gdk = $false
    if ($dirs.Count) { $gdk = $true }
    elseif ($pkg -and $pkg.InstallLocation -match 'XboxGames|WindowsApps\\MSIXVC') { $gdk = $true }
    return @{ Installed = [bool]($pkg -or $dirs.Count); Version = $(if ($pkg) { [string]$pkg.Version } else { '' }); Gdk = $gdk; Dirs = $dirs; Preview = [bool]($pkg -and $pkg.Name -match 'Beta') }
}

# Lê tudo e devolve a lista de itens (cada um com Id, Grupo, nível e se dá para consertar)
function Get-AstraBedrockState {
    Write-AstraLog 'FIXS: verificando o que o Minecraft Bedrock precisa...'
    $items = New-Object System.Collections.ArrayList
    $add = { param($h) [void]$items.Add($h) }

    # Jogo
    $mc = Find-AstraMinecraftBedrock
    $build = 0
    try { $build = [int](Get-AstraRegValue -Path 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'CurrentBuildNumber').Value } catch { }
    & $add @{ Id = 'winver'; Group = 'Jogo'; Title = 'Versão do Windows'; Level = $(if ($build -ge 19041) { 'ok' } else { 'bad' }); Detail = $(if ($build -ge 19041) { "Build ${build}: compatível com o Minecraft for Windows." } else { "Build ${build}: o Minecraft for Windows pede o Windows 10 versão 2004 (build 19041) ou mais novo. Atualize pelo Windows Update." }); Fix = $false }
    if ($mc.Installed) {
        $d = "Instalado$(if ($mc.Version) { " (versão $($mc.Version))" })$(if ($mc.Preview) { ', Preview' })."
        if ($mc.Dirs.Count) { $d += " Pasta: $($mc.Dirs[0])." }
        if (-not $mc.Gdk) { $d += ' É a versão antiga (UWP): a Microsoft trocou o Bedrock para o formato novo (GDK) na 1.21.120. Atualize pela Microsoft Store.' }
        & $add @{ Id = 'game'; Group = 'Jogo'; Title = 'Minecraft for Windows (Bedrock)'; Level = $(if ($mc.Gdk) { 'ok' } else { 'warn' }); Detail = $d; Fix = $false; Open = $true }
    } else {
        & $add @{ Id = 'game'; Group = 'Jogo'; Title = 'Minecraft for Windows (Bedrock)'; Level = 'info'; Detail = 'Não encontrei o jogo instalado. Conserte os itens abaixo primeiro e depois instale pela Microsoft Store (ou pelo Minecraft Launcher).'; Fix = $false; Store = '9NBLGGH2JHXJ' }
    }

    # Apps da Microsoft
    $wg = $null
    foreach ($p in (Get-AstraBedrockPackages)) {
        $pk = Get-AstraBedrockAppx $p.Name
        $lv = 'ok'; $det = "$($p.What)"
        if ($pk) {
            $det += " Versão $($pk.Version)."
            if ([string]$pk.Status -and [string]$pk.Status -ne 'Ok') { $lv = 'bad'; $det += " O Windows marca o pacote como danificado ($($pk.Status)): o Astra registra de novo." }
            if ($p.Name -eq 'Microsoft.DesktopAppInstaller') {
                $wg = Test-AstraWinget
                if ($wg.State -ne 'ok') { $lv = 'bad'; $det += ' O comando winget não está funcionando: o Astra repara.' }
            }
        } else {
            $lv = switch ($p.Need) { 'req' { 'bad' } 'rec' { 'warn' } default { 'info' } }
            $det += ' Não está instalado.'
        }
        # Opcionais só aparecem como informação: o Astra não instala sozinho
        & $add @{ Id = "pkg:$($p.Name)"; Group = 'Apps da Microsoft'; Title = $p.Title; Level = $lv; Detail = $det; Fix = ($lv -in 'bad', 'warn'); Store = $(if ($lv -eq 'info' -and $p.StoreId) { $p.StoreId } else { $null }) }
    }

    # Componentes
    $names = Get-AstraUninstallNames
    $hasGi = [bool](@($names.Keys | Where-Object { $_ -match '^Microsoft GameInput' }).Count) -or [bool](Get-Service -Name 'GameInputSvc' -ErrorAction SilentlyContinue)
    & $add @{ Id = 'gameinput'; Group = 'Componentes'; Title = 'Microsoft GameInput'; Level = $(if ($hasGi) { 'ok' } else { 'warn' }); Detail = $(if ($hasGi) { 'Instalado. É o que o Minecraft usa para ler teclado, mouse e controle.' } else { 'Não encontrado. O Minecraft tenta instalar sozinho ao abrir e às vezes trava em "Instalando dependências". O Astra instala pelo winget.' }); Fix = (-not $hasGi) }
    foreach ($arch in 'x64', 'x86') {
        $has = [bool](@($names.Keys | Where-Object { $_ -match "Visual C\+\+ (2015-20\d\d|v14).*$arch" }).Count)
        & $add @{ Id = "vc:$arch"; Group = 'Componentes'; Title = "Visual C++ 2015-2022 ($arch)"; Level = $(if ($has) { 'ok' } else { 'warn' }); Detail = $(if ($has) { 'Instalado.' } else { 'Não instalado. Vários componentes de jogo da Microsoft dependem dele. O Astra baixa do site da Microsoft e confere a assinatura.' }); Fix = (-not $has) }
    }
    $vcl = @()
    try { $vcl = @(Get-AppxPackage -AllUsers -Name 'Microsoft.VCLibs.140.00.UWPDesktop' -ErrorAction Stop | Where-Object { [string]$_.Architecture -match 'X64' }) } catch { try { $vcl = @(Get-AppxPackage -Name 'Microsoft.VCLibs.140.00.UWPDesktop' -ErrorAction Stop) } catch { } }
    & $add @{ Id = 'vclibs'; Group = 'Componentes'; Title = 'VCLibs para apps (Microsoft.VCLibs.140.00)'; Level = $(if ($vcl.Count) { 'ok' } else { 'warn' }); Detail = $(if ($vcl.Count) { 'Instalado.' } else { 'Biblioteca que o Launcher e apps da Store usam. Não encontrada: o Astra instala o pacote oficial da Microsoft.' }); Fix = (-not $vcl.Count) }

    # Serviços
    foreach ($s in (Get-AstraBedrockServices)) {
        $st = Get-AstraServiceStartup -Name $s.Name
        if ($null -eq $st) {
            if ($s.Pkg) { continue }   # vem junto com o pacote (já aparece acima)
            & $add @{ Id = "svc:$($s.Name)"; Group = 'Serviços do Windows'; Title = $s.Title; Level = 'warn'; Detail = "O serviço $($s.Name) não existe neste Windows (pode ter sido removido por algum otimizador). Se o jogo não abrir, use Reparar o Windows em Ferramentas."; Fix = $false }
            continue
        }
        $lv = 'ok'; $det = "$($s.Name): " + $(switch ($st) { 'Automatic' { 'automático' } 'AutomaticDelayed' { 'automático (atraso)' } 'Manual' { 'manual' } 'Disabled' { 'DESATIVADO' } default { $st } })
        if ($st -eq 'Disabled') { $lv = $(if ($s.Need -eq 'req') { 'bad' } else { 'warn' }); $det += '. Precisa estar ligado para o Minecraft funcionar direito.' }
        elseif ($s.Want -match '^Automatic' -and $st -eq 'Manual') { $lv = 'warn'; $det += '. O padrão do Windows é automático; em manual a Store e os jogos podem dizer que o Gaming Services não está rodando.' }
        & $add @{ Id = "svc:$($s.Name)"; Group = 'Serviços do Windows'; Title = $s.Title; Level = $lv; Detail = $det; Fix = ($lv -ne 'ok') }
    }

    # Bloqueios
    foreach ($p in (Get-AstraBedrockPolicies)) {
        $v = Get-AstraRegValue -Path $p.Path -Name $p.Name
        if ($v.Exists -and (@($p.Bad) -contains [int]$v.Value)) {
            & $add @{ Id = "pol:$($p.Id)"; Group = 'Bloqueios'; Title = $p.Title; Level = 'bad'; Detail = "Política $($p.Name) = $($v.Value) em $($p.Path). Costuma vir de otimizadores ou scripts de debloat. O Astra faz backup e remove."; Fix = $true }
        }
    }
    $hl = @(Get-AstraBedrockHostsLines)
    & $add @{ Id = 'hosts'; Group = 'Bloqueios'; Title = 'Arquivo hosts'; Level = $(if ($hl.Count) { 'bad' } else { 'ok' }); Detail = $(if ($hl.Count) { "Bloqueia $($hl.Count) endereço(s) que o Minecraft, a Xbox ou a Store usam: $((@($hl) | Select-Object -First 6) -join ', ')$(if ($hl.Count -gt 6) { '...' }). Isso impede o login e o download. O Astra faz backup e desativa só essas linhas." } else { 'Nenhum endereço da Xbox, Minecraft ou Store bloqueado.' }); Fix = [bool]$hl.Count }
    $off = Get-AstraClockOffset
    if ($null -eq $off) {
        & $add @{ Id = 'clock'; Group = 'Bloqueios'; Title = 'Relógio do PC'; Level = 'info'; Detail = 'Não deu para comparar com o horário da internet (sem conexão ou bloqueado). Relógio errado faz o login da Xbox falhar.'; Fix = $true }
    } else {
        & $add @{ Id = 'clock'; Group = 'Bloqueios'; Title = 'Relógio do PC'; Level = $(if ($off -gt 120) { 'bad' } else { 'ok' }); Detail = $(if ($off -gt 120) { "Está $([math]::Round($off)) segundos fora do horário certo. Com o relógio errado o login da conta Microsoft/Xbox falha. O Astra sincroniza." } else { 'Certo (diferença de ' + [math]::Round($off, 1) + ' s).' }); Fix = ($off -gt 120) }
    }

    $bad = @($items | Where-Object { $_.Level -eq 'bad' }).Count
    $warn = @($items | Where-Object { $_.Level -eq 'warn' }).Count
    Write-AstraLog "FIXS: Minecraft Bedrock verificado ($bad problema(s), $warn aviso(s))." $(if ($bad) { 'AVISO' } else { 'OK' })
    return @{ Items = $items.ToArray(); Game = $mc; Bad = $bad; Warn = $warn; Ext = @((Get-AstraState).applied | Where-Object { $_.id -eq 'ext-xbox' }).Count -gt 0 }
}

# ---------- Consertos ----------
function Get-AstraBedrockBackupDir {
    $d = Join-Path (Get-AstraDataPath) 'backups'
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    return $d
}

# Roda um comando como SYSTEM por uma tarefa agendada temporária. Alguns serviços
# (Otimização de Entrega, Windows Update travado por "bloqueadores") recusam até o administrador.
# O script fica na pasta protegida do Astra, onde só administradores escrevem.
function Invoke-AstraAsSystem {
    param([Parameter(Mandatory)][string]$Script, [int]$TimeoutSec = 90)
    $dir = Get-AstraSecureDir -Name 'system'
    $ps1 = Join-Path $dir 'run.ps1'
    $log = Join-Path $dir 'out.txt'
    Set-Content -LiteralPath $ps1 -Value $Script -Encoding UTF8
    $name = 'AstraCleaner-Fix-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -NonInteractive -Command `"& '$ps1' *> '$log'`""
    $pr = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName $name -Action $act -Principal $pr -Force | Out-Null
    try {
        Start-ScheduledTask -TaskName $name
        $t0 = Get-Date
        do {
            Start-Sleep -Milliseconds 500
            $st = [string](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue).State
        } while (($st -eq 'Running' -or $st -eq 'Queued') -and ((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec)
    } finally {
        Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    }
    $out = if (Test-Path -LiteralPath $log) { (Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue) } else { '' }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    return [string]$out
}

function Set-AstraBedrockService {
    param([string]$Name, [string]$Want)
    $map = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand' }
    $start = switch ($Want) { 'Automatic' { 2 } 'AutomaticDelayed' { 2 } default { 3 } }
    $done = $false
    # 1) Do jeito normal
    try { Set-AstraServiceStartup -Name $Name -Startup $Want; $done = $true } catch { }
    # 2) Pelo registro (vale depois de reiniciar)
    if (-not $done) {
        try {
            $k = "HKLM\SYSTEM\CurrentControlSet\Services\$Name"
            Set-AstraRegValue -Path $k -Name 'Start' -Type 'DWord' -Value $start
            if ($Want -eq 'AutomaticDelayed') { Set-AstraRegValue -Path $k -Name 'DelayedAutostart' -Type 'DWord' -Value 1 }
            $done = ((Get-AstraServiceStartup -Name $Name) -ne 'Disabled')
            if ($done) { Write-AstraLog "  ${Name}: ajustado pelo registro (vale depois de reiniciar)." }
        } catch { }
    }
    # 3) Como SYSTEM (o Windows protege alguns serviços até do administrador)
    if (-not $done) {
        Write-AstraLog "  ${Name}: o Windows recusou para o administrador. Tentando como SYSTEM..."
        $delayed = if ($Want -eq 'AutomaticDelayed') { 1 } else { 0 }
        # Como SYSTEM: assume a posse da chave do serviço, tira bloqueios (regras "negar"), grava o
        # tipo de inicialização e devolve o dono e as permissões originais (menos os bloqueios).
        $out = Invoke-AstraAsSystem -Script @"
`$ErrorActionPreference = 'Continue'
`$name = '$Name'; `$start = $start; `$delayed = $delayed; `$scMode = '$($map[$Want])'
sc.exe config `$name start= `$scMode | Out-Null
if (`$LASTEXITCODE -eq 0) { 'OK sc'; return }
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class AstraPriv {
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr h, int acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool all, ref TP st, int len, IntPtr p, IntPtr r);
  [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
  [StructLayout(LayoutKind.Sequential, Pack=1)] struct TP { public int Count; public long Luid; public int Attr; }
  public static bool Enable(string priv) {
    IntPtr tok; if (!OpenProcessToken(GetCurrentProcess(), 0x28, out tok)) return false;
    TP tp; tp.Count = 1; tp.Attr = 2; if (!LookupPrivilegeValue(null, priv, out tp.Luid)) return false;
    return AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
  }
}
'@
foreach (`$p in 'SeTakeOwnershipPrivilege', 'SeRestorePrivilege', 'SeBackupPrivilege') { [void][AstraPriv]::Enable(`$p) }
`$path = "SYSTEM\CurrentControlSet\Services\`$name"
`$admins = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-544')
`$system = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-18')
`$hk = [Microsoft.Win32.Registry]::LocalMachine
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ReadPermissions)
`$orig = `$k.GetAccessControl('All'); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::TakeOwnership)
`$a = New-Object System.Security.AccessControl.RegistrySecurity; `$a.SetOwner(`$admins); `$k.SetAccessControl(`$a); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ChangePermissions)
`$a = `$k.GetAccessControl('Access')
foreach (`$r in @(`$a.GetAccessRules(`$true, `$false, [System.Security.Principal.SecurityIdentifier]))) { if (`$r.AccessControlType -eq 'Deny') { [void]`$a.RemoveAccessRuleSpecific(`$r) } }
foreach (`$sid in `$system, `$admins) { `$a.AddAccessRule((New-Object System.Security.AccessControl.RegistryAccessRule(`$sid, 'FullControl', 'ContainerInherit', 'None', 'Allow'))) }
`$k.SetAccessControl(`$a); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, `$true)
`$k.SetValue('Start', `$start, 'DWord')
if (`$delayed) { `$k.SetValue('DelayedAutostart', 1, 'DWord') }
`$k.Close()
'OK registro'
# Devolve dono e permissões originais, sem as regras de bloqueio
try {
  foreach (`$r in @(`$orig.GetAccessRules(`$true, `$false, [System.Security.Principal.SecurityIdentifier]))) { if (`$r.AccessControlType -eq 'Deny') { [void]`$orig.RemoveAccessRuleSpecific(`$r) } }
  `$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, ([System.Security.AccessControl.RegistryRights]::ChangePermissions -bor [System.Security.AccessControl.RegistryRights]::TakeOwnership))
  `$k.SetAccessControl(`$orig); `$k.Close(); 'OK permissoes restauradas'
} catch { "AVISO permissoes: `$(`$_.Exception.Message)" }
"@
        $done = ((Get-AstraServiceStartup -Name $Name) -ne 'Disabled')
        if (-not $done) {
            $msg = (($out -split "`r?`n") | Where-Object { $_ -match '\w' } | Select-Object -Last 2) -join ' '
            throw "O Windows não deixou ligar o serviço $Name, nem como SYSTEM ($msg). Algum programa travou as permissões dele (por exemplo o Windows Update Blocker ou o WUB: abra o programa e clique em Ativar/Enable). Depois clique em Consertar de novo."
        }
        Write-AstraLog "  ${Name}: ligado como SYSTEM." 'OK'
    }
    if ($Want -match '^Automatic') { try { Start-Service -Name $Name -ErrorAction Stop } catch { } }
}

# Instala um app da Microsoft Store pelo winget; se não der, abre a página dele na Store
function Install-AstraStoreApp {
    param([string]$StoreId, [string]$Title)
    $wg = Test-AstraWinget
    if ($wg.State -ne 'ok') { try { [void](Install-AstraWinget); $wg = Test-AstraWinget } catch { Write-AstraLog "  winget: $($_.Exception.Message)" 'AVISO' } }
    if ($wg.State -eq 'ok') {
        Write-AstraLog "FIXS: instalando $Title pela Microsoft Store..."
        $out = @(& $wg.Path install --id $StoreId --source msstore --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | ForEach-Object { [string]$_ })
        $code = $LASTEXITCODE
        if ($code -eq 0 -or ($out -join ' ') -match 'already installed|já está instalado|No newer|Nenhuma atualização') { Write-AstraLog "  $Title instalado." 'OK'; return $true }
        Write-AstraLog "  winget terminou com código $code. $((@($out | Where-Object { $_ -match '\w' }) | Select-Object -Last 2) -join ' ')" 'AVISO'
    }
    Write-AstraLog "  Abrindo a página de $Title na Microsoft Store para instalar na mão." 'AVISO'
    try { Start-Process "ms-windows-store://pdp/?productid=$StoreId" } catch { }
    return $false
}

function Register-AstraAppx {
    param([string]$Name)
    $ok = $false
    foreach ($p in @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction SilentlyContinue)) {
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage $p.PackageFamilyName -ErrorAction Stop; $ok = $true; break } catch { }
        $m = Join-Path $p.InstallLocation 'AppxManifest.xml'
        if (Test-Path -LiteralPath $m) { try { Add-AppxPackage -DisableDevelopmentMode -Register $m -ErrorAction Stop; $ok = $true; break } catch { Write-AstraLog "  ${Name}: $($_.Exception.Message)" 'AVISO' } }
    }
    return $ok
}

function Install-AstraBedrockVc {
    param([string]$Arch)
    $dir = Get-AstraSecureDir -Name "vc-$Arch"
    $file = Join-Path $dir "vc_redist.$Arch.exe"
    Write-AstraLog "FIXS: baixando o Visual C++ 2015-2022 ($Arch) da Microsoft..."
    Get-AstraFileFromWeb "https://aka.ms/vs/17/release/vc_redist.$Arch.exe" $file
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status))" }
    $p = Start-Process -FilePath $file -ArgumentList '/install /quiet /norestart' -Wait -PassThru -WindowStyle Hidden
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    if ($p.ExitCode -notin 0, 1638, 3010) { throw "o instalador terminou com código $($p.ExitCode)" }
    Write-AstraLog "  Visual C++ ($Arch) instalado." 'OK'
}

function Install-AstraBedrockVcLibs {
    $dir = Get-AstraSecureDir -Name 'vclibs'
    $file = Join-Path $dir 'Microsoft.VCLibs.x64.14.00.Desktop.appx'
    Write-AstraLog 'FIXS: baixando o VCLibs da Microsoft...'
    Get-AstraFileFromWeb 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx' $file
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status))" }
    try { Add-AppxPackage -Path $file -ErrorAction Stop }
    catch { if ($_.Exception.Message -notmatch '0x80073D06|higher version|versão superior') { throw } }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    Write-AstraLog '  VCLibs instalado.' 'OK'
}

function Install-AstraBedrockGameInput {
    $wg = Test-AstraWinget
    if ($wg.State -ne 'ok') { [void](Install-AstraWinget); $wg = Test-AstraWinget }
    if ($wg.State -ne 'ok') { throw 'o winget não está funcionando' }
    for ($i = 0; $i -lt 2; $i++) {
        Write-AstraLog 'FIXS: instalando o Microsoft GameInput...'
        $out = @(& $wg.Path install --id Microsoft.GameInput --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | ForEach-Object { [string]$_ })
        if ($LASTEXITCODE -eq 0 -or ($out -join ' ') -match 'already installed|já está instalado') { Write-AstraLog '  GameInput instalado.' 'OK'; return }
        # 1618 = outra instalação em andamento (o erro "Another installation is in progress" do Minecraft)
        if (($out -join ' ') -match '1618|another installation|outra instalação') {
            Write-AstraLog '  Outra instalação estava travada; reiniciando o Windows Installer e tentando de novo...'
            Restart-Service -Name msiserver -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 3
            continue
        }
        throw "winget terminou com código $LASTEXITCODE"
    }
    throw 'o Windows Installer continua ocupado. Reinicie o PC e tente de novo.'
}

function Repair-AstraBedrockHosts {
    $file = Join-Path $env:windir 'System32\drivers\etc\hosts'
    $bak = Join-Path (Get-AstraBedrockBackupDir) ('hosts-{0}.bak' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    Copy-Item -LiteralPath $file -Destination $bak -Force
    $pat = Get-AstraBedrockHostsPattern
    $n = 0
    $lines = @(Get-Content -LiteralPath $file -ErrorAction Stop) | ForEach-Object {
        $l = [string]$_
        $t = $l.Trim()
        $hit = $false
        if ($t -and -not $t.StartsWith('#')) {
            $parts = @(($t -split '#')[0].Trim() -split '\s+' | Where-Object { $_ })
            if ($parts.Count -ge 2) { foreach ($h in $parts[1..($parts.Count - 1)]) { if ($h -match $pat) { $hit = $true } } }
        }
        if ($hit) { $n++; "# [Astra FIXS] $l" } else { $l }
    }
    $item = Get-Item -LiteralPath $file -Force
    if ($item.IsReadOnly) { $item.IsReadOnly = $false }
    [System.IO.File]::WriteAllLines($file, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
    & ipconfig.exe /flushdns 2>&1 | Out-Null
    Write-AstraLog "FIXS: $n linha(s) do hosts desativada(s). Backup em $bak" 'OK'
}

function Sync-AstraBedrockClock {
    if ((Get-AstraServiceStartup -Name 'W32Time') -eq 'Disabled') { Set-AstraBedrockService -Name 'W32Time' -Want 'Manual' }
    try { Start-Service -Name W32Time -ErrorAction Stop } catch { }
    $out = (& w32tm.exe /resync /force 2>&1) -join ' '
    if ($LASTEXITCODE -ne 0) {
        & w32tm.exe /config /manualpeerlist:'time.windows.com,0x9' /syncfromflags:manual /update 2>&1 | Out-Null
        Start-Sleep -Seconds 2
        $out = (& w32tm.exe /resync /force 2>&1) -join ' '
    }
    if ($LASTEXITCODE -eq 0) { Write-AstraLog 'FIXS: relógio sincronizado com time.windows.com.' 'OK' } else { Write-AstraLog "FIXS: não consegui sincronizar o relógio ($out). Ajuste em Configurações > Hora e idioma > Sincronizar agora." 'AVISO' }
}

function Reset-AstraStoreCache {
    Write-AstraLog 'FIXS: limpando o cache da Microsoft Store (wsreset)...'
    $p = Start-Process -FilePath (Join-Path $env:windir 'System32\wsreset.exe') -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(120000)) { Write-AstraLog '  wsreset demorou demais; seguindo.' 'AVISO' }
    Start-Sleep -Seconds 2
    Get-Process -Name 'WinStore.App' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Write-AstraLog '  Cache da Store limpo.' 'OK'
}

# Instala/repara o Gaming Services com a Gaming Services Repair Tool oficial da Xbox (não depende da Microsoft Store).
# Link da página de suporte da Xbox: https://support.xbox.com/help/games-apps/troubleshooting/gaming-services-repair-tool
function Invoke-AstraGamingRepairTool {
    $dir = Get-AstraSecureDir -Name 'gamingrepair'
    $file = Join-Path $dir 'GamingRepairTool.exe'
    Write-AstraLog 'FIXS: baixando a Gaming Services Repair Tool oficial (aka.ms/GamingRepairTool)...'
    try { Get-AstraFileFromWeb 'https://aka.ms/GamingRepairTool' $file }
    catch {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        try { Start-Process 'https://support.xbox.com/help/games-apps/troubleshooting/gaming-services-repair-tool' } catch { }
        throw "não consegui baixar ($($_.Exception.Message)); abri a página oficial para baixar na mão"
    }
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status), $($sig.Signer)): o arquivo foi apagado sem rodar" }
    Write-AstraLog "  Assinatura válida de $($sig.Signer). Abrindo a ferramenta: ela roda numa janela preta e no final pergunta Y/N (é só a opinião sobre a ferramenta)." 'OK'
    foreach ($svc in 'GamingServices', 'GamingServicesNet') { if ((Get-AstraServiceStartup -Name $svc) -eq 'Disabled') { Set-AstraBedrockService -Name $svc -Want 'Automatic' } }
    $p = Start-Process -FilePath $file -WorkingDirectory $dir -PassThru
    if (-not $p.WaitForExit(1800000)) { Write-AstraLog '  A ferramenta ainda está aberta; seguindo. Responda Y/N na janela dela para fechar.' 'AVISO' }
    elseif ($p.ExitCode -ne 0) {
        $hex = ''
        try { $hex = '0x{0:X8}' -f ([int]$p.ExitCode) } catch { }
        Write-AstraLog "  A ferramenta terminou com código $($p.ExitCode) ($hex)." 'AVISO'
    }
    $code = 0
    try { $code = [int]$p.ExitCode } catch { }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($svc in 'GamingServices', 'GamingServicesNet') { try { Start-Service -Name $svc -ErrorAction Stop } catch { } }
    if (-not (Get-AstraBedrockAppx 'Microsoft.GamingServices')) {
        # 0x8007007E (módulo não encontrado) costuma aparecer quando o Windows Update ou a Otimização de Entrega
        # acabaram de ser religados: o Windows só carrega esses serviços direito depois de reiniciar
        if ($code -eq -2147023746 -or $Script:AstraSvcJustFixed) { throw 'o Windows precisa reiniciar antes (os serviços de download acabaram de ser religados). Reinicie o PC e clique em Consertar de novo no Gaming Services' }
        throw 'o Gaming Services ainda não aparece instalado. Reinicie o PC e rode de novo'
    }
    Write-AstraLog '  Gaming Services instalado e reparado.' 'OK'
}

# Copia os mundos, packs e configurações para Documentos (antes de reinstalar ou mexer)
function Backup-AstraBedrockWorlds {
    $docs = [Environment]::GetFolderPath('MyDocuments')
    $dest = Join-Path $docs ('Astra - Backup Minecraft\{0}' -f (Get-Date -Format 'yyyy-MM-dd_HHmm'))
    $src = @(
        @{ P = Join-Path $env:APPDATA 'Minecraft Bedrock'; N = 'Minecraft Bedrock' }
        @{ P = Join-Path $env:APPDATA 'Minecraft Bedrock Preview'; N = 'Minecraft Bedrock Preview' }
        @{ P = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.MinecraftUWP_8wekyb3d8bbwe\LocalState\games\com.mojang'; N = 'UWP antigo\com.mojang' }
    )
    $n = 0
    foreach ($s in $src) {
        if (-not (Test-Path -LiteralPath $s.P)) { continue }
        $to = Join-Path $dest $s.N
        Write-AstraLog "FIXS: copiando $($s.P)..."
        New-Item -ItemType Directory -Path $to -Force | Out-Null
        & robocopy.exe $s.P $to /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP 2>&1 | Out-Null
        if ($LASTEXITCODE -lt 8) { $n++ } else { Write-AstraLog "  robocopy terminou com código $LASTEXITCODE." 'AVISO' }
    }
    if ($n -eq 0) { Write-AstraLog 'FIXS: não encontrei mundos do Minecraft Bedrock neste usuário.' 'AVISO'; return '' }
    Write-AstraLog "FIXS: backup salvo em $dest" 'OK'
    return $dest
}

# Aplica os consertos escolhidos (Ids da lista de Get-AstraBedrockState) e ferramentas (tool:*)
function Invoke-AstraBedrockFix {
    param([string[]]$Ids = @(), [switch]$RestorePoint)
    $done = New-Object System.Collections.ArrayList; $fail = New-Object System.Collections.ArrayList; $notes = New-Object System.Collections.ArrayList
    $ids = @($Ids | Where-Object { $_ })
    if ($RestorePoint) { [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do FIXS Minecraft') }
    $run = {
        param([string]$Label, [scriptblock]$Do)
        try { & $Do; [void]$done.Add($Label) } catch { Write-AstraLog "FIXS: $Label falhou: $($_.Exception.Message)" 'AVISO'; [void]$fail.Add($Label) }
    }

    # 1. Serviços (se o "Serviços do Xbox" do modo Extremo estiver aplicado, desfaz ele, que volta tudo como era)
    $svcIds = @($ids | Where-Object { $_ -like 'svc:*' })
    if ($svcIds.Count) {
        if (@((Get-AstraState).applied | Where-Object { $_.id -eq 'ext-xbox' }).Count -and @($svcIds | Where-Object { $_ -match 'Xbl|Xbox' }).Count) {
            Write-AstraLog 'FIXS: desfazendo "Serviços do Xbox" (Extremo), que desliga o login da Xbox.'
            [void](Undo-AstraTweak -Id 'ext-xbox')
            [void]$notes.Add('Desfiz o ajuste Extremo "Serviços do Xbox".')
        }
        $all = Get-AstraBedrockServices
        foreach ($id in $svcIds) {
            $s = $all | Where-Object { "svc:$($_.Name)" -eq $id } | Select-Object -First 1
            if (-not $s) { continue }
            $cur = Get-AstraServiceStartup -Name $s.Name
            if ($null -eq $cur -or $cur -eq $s.Want -or ($cur -match '^Automatic' -and $s.Want -eq 'Manual')) { continue }
            & $run $s.Title { Write-AstraLog "FIXS: serviço $($s.Name) -> $($s.Want)"; Set-AstraBedrockService -Name $s.Name -Want $s.Want; if ($s.Name -in 'wuauserv', 'DoSvc', 'BITS', 'InstallService', 'AppXSvc', 'ClipSVC') { $Script:AstraSvcJustFixed = $true } }
        }
    }
    # 2. Políticas
    foreach ($p in (Get-AstraBedrockPolicies)) {
        if ($ids -notcontains "pol:$($p.Id)") { continue }
        & $run $p.Title {
            $bak = Join-Path (Get-AstraBedrockBackupDir) ('politica-{0}-{1}.reg' -f $p.Id, (Get-Date -Format 'yyyyMMdd-HHmmss'))
            & reg.exe export ($p.Path -replace '^HKLM', 'HKEY_LOCAL_MACHINE') $bak /y 2>&1 | Out-Null
            Remove-AstraRegValue -Path $p.Path -Name $p.Name
            Write-AstraLog "FIXS: política $($p.Name) removida (backup em $bak)." 'OK'
        }
    }
    # 3. hosts e relógio
    if ($ids -contains 'hosts') { & $run 'Arquivo hosts' { Repair-AstraBedrockHosts } }
    if ($ids -contains 'clock') { & $run 'Relógio do PC' { Sync-AstraBedrockClock } }
    # 4. Componentes
    if ($ids -contains 'pkg:Microsoft.DesktopAppInstaller') { & $run 'Instalador de Aplicativos (winget)' { Write-AstraLog ([string](Install-AstraWinget)) } }
    if ($ids -contains 'vc:x64') { & $run 'Visual C++ (x64)' { Install-AstraBedrockVc -Arch 'x64' } }
    if ($ids -contains 'vc:x86') { & $run 'Visual C++ (x86)' { Install-AstraBedrockVc -Arch 'x86' } }
    if ($ids -contains 'vclibs') { & $run 'VCLibs' { Install-AstraBedrockVcLibs } }
    if ($ids -contains 'gameinput') { & $run 'Microsoft GameInput' { Install-AstraBedrockGameInput } }
    # 5. Gaming Services: sempre pela ferramenta oficial de reparo da Xbox, sem depender da Store
    if ($ids -contains 'pkg:Microsoft.GamingServices' -or $ids -contains 'tool:gamingservices') { & $run 'Gaming Services (ferramenta oficial de reparo)' { Invoke-AstraGamingRepairTool } }
    # 6. Outros apps da Microsoft (Store primeiro, porque os outros vêm dela)
    foreach ($p in (Get-AstraBedrockPackages)) {
        if ($p.Name -in 'Microsoft.DesktopAppInstaller', 'Microsoft.GamingServices' -or $ids -notcontains "pkg:$($p.Name)") { continue }
        & $run $p.Title {
            $pk = Get-AstraBedrockAppx $p.Name
            if ($pk) {
                Write-AstraLog "FIXS: registrando de novo $($p.Title)..."
                if (-not (Register-AstraAppx $p.Name)) { if ($p.StoreId) { if (-not (Install-AstraStoreApp -StoreId $p.StoreId -Title $p.Title)) { throw 'abri a Store para concluir' } } else { throw 'não deu para registrar' } }
            } elseif ($p.Name -eq 'Microsoft.WindowsStore') {
                Write-AstraLog 'FIXS: reinstalando a Microsoft Store (wsreset -i)...'
                $x = Start-Process -FilePath (Join-Path $env:windir 'System32\wsreset.exe') -ArgumentList '-i' -PassThru -WindowStyle Hidden
                [void]$x.WaitForExit(300000)
                if (-not (Get-AstraBedrockAppx $p.Name)) { throw 'a Store ainda não apareceu; ela termina de instalar sozinha em alguns minutos' }
            } else {
                if (-not (Install-AstraStoreApp -StoreId $p.StoreId -Title $p.Title)) { throw 'abri a Store para concluir' }
            }
            if ($p.Name -eq 'Microsoft.GamingServices') { foreach ($svc in 'GamingServices', 'GamingServicesNet') { try { Start-Service -Name $svc -ErrorAction Stop } catch { } } }
        }
    }
    # 7. Ferramentas
    if ($ids -contains 'tool:backup') { & $run 'Backup dos mundos' { $d = Backup-AstraBedrockWorlds; if ($d) { [void]$notes.Add("Backup salvo em $d") } else { throw 'nenhum mundo encontrado' } } }
    if ($ids -contains 'tool:reregister') {
        & $run 'Registrar de novo os apps da Xbox e da Store' {
            foreach ($n in 'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller', 'Microsoft.XboxIdentityProvider', 'Microsoft.Xbox.TCUI', 'Microsoft.4297127D64EC6') {
                if (Get-AstraBedrockAppx $n) { Write-AstraLog "FIXS: registrando $n..."; [void](Register-AstraAppx $n) }
            }
        }
    }
    if ($ids -contains 'tool:wsreset') { & $run 'Cache da Microsoft Store' { Reset-AstraStoreCache } }

    Write-AstraLog "FIXS: $($done.Count) conserto(s) feito(s)$(if ($fail.Count) { ", $($fail.Count) com problema" })." $(if ($fail.Count) { 'AVISO' } else { 'OK' })
    $state = Get-AstraBedrockState
    return @{ Done = $done.ToArray(); Fail = $fail.ToArray(); Notes = $notes.ToArray(); State = $state }
}
# ===== src\ui\Gui.ps1 =====
# Astra Cleaner Optimizations - interface WPF
# O trabalho pesado roda em um runspace separado para a janela não travar.
# O log chega à interface por uma fila (ConcurrentQueue) lida por um DispatcherTimer.

# ---------------- Utilitários visuais ----------------
function New-AstraBrush {
    param([string]$Hex)
    return (New-Object System.Windows.Media.BrushConverter).ConvertFromString($Hex)
}

function New-AstraThickness {
    param([double]$L, [double]$T, [double]$R, [double]$B)
    return New-Object System.Windows.Thickness($L, $T, $R, $B)
}

function New-AstraText {
    param([string]$Text, [double]$Size = 13, [string]$Color = '#ECECEE', [switch]$Bold, [switch]$Wrap)
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.FontSize = $Size
    $t.Foreground = New-AstraBrush $Color
    if ($Bold) { $t.FontWeight = [System.Windows.FontWeights]::SemiBold }
    if ($Wrap) { $t.TextWrapping = 'Wrap' }
    return $t
}

function New-AstraIconTile {
    param([int]$Glyph, [string]$Color, [double]$Size = 42)
    $b = New-Object System.Windows.Controls.Border
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $b.Background = New-AstraBrush '#1C1C1F'
    $b.VerticalAlignment = 'Top'
    $t = New-AstraText -Text ([string][char]$Glyph) -Size 17 -Color $Color
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    return $b
}

function New-AstraBadge {
    param([string]$Text, [string]$Hex)
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $b.Padding = New-AstraThickness 8 2 8 3
    $b.Margin = New-AstraThickness 0 0 6 0
    $b.Background = New-AstraBrush '#1A1A1D'
    $b.Child = New-AstraText -Text $Text -Size 11 -Color $Hex
    return $b
}

function New-AstraCard {
    $c = New-Object System.Windows.Controls.Border
    $c.Background = New-AstraBrush '#131315'
    $c.BorderBrush = New-AstraBrush '#202023'
    $c.BorderThickness = New-AstraThickness 1 1 1 1
    $c.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $c.Padding = New-AstraThickness 18 16 18 16
    $c.Margin = New-AstraThickness 0 0 12 12
    return $c
}

function Set-AstraCardSelected {
    param($Card, [bool]$Selected)
    if ($Selected) {
        $Card.BorderBrush = New-AstraBrush '#52525B'
        $Card.Background = New-AstraBrush '#19191C'
    } else {
        $Card.BorderBrush = New-AstraBrush '#202023'
        $Card.Background = New-AstraBrush '#131315'
    }
}

function New-AstraGrid {
    param([string[]]$Columns)
    $g = New-Object System.Windows.Controls.Grid
    foreach ($c in $Columns) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition
        if ($c -eq 'auto') { $cd.Width = [System.Windows.GridLength]::Auto }
        elseif ($c -match '^(\d+)px$') { $cd.Width = New-Object System.Windows.GridLength([double]$Matches[1], [System.Windows.GridUnitType]::Pixel) }
        else { $cd.Width = New-Object System.Windows.GridLength([double]$c, [System.Windows.GridUnitType]::Star) }
        $g.ColumnDefinitions.Add($cd)
    }
    return $g
}

function Get-AstraCategoryMeta {
    param([string]$Category)
    switch ($Category) {
        'Desempenho'  { return @{ Color = '#A1A1AA'; Glyph = 0xE945 } }
        'Jogos'       { return @{ Color = '#A1A1AA'; Glyph = 0xE7FC } }
        'Sistema'     { return @{ Color = '#A1A1AA'; Glyph = 0xE770 } }
        'Privacidade' { return @{ Color = '#A1A1AA'; Glyph = 0xE72E } }
        'Interface'   { return @{ Color = '#A1A1AA'; Glyph = 0xE771 } }
        'Rede'        { return @{ Color = '#A1A1AA'; Glyph = 0xE701 } }
    }
    return @{ Color = '#A1A1AA'; Glyph = 0xE713 }
}

function Get-AstraLevelColor {
    param([string]$Kind, [string]$Level)
    return '#8A8A93'
}

# Desenha um arco de progresso (anel) dentro de um quadrado de $Size px
function Set-AstraArc {
    param($Path, [double]$Percent, [double]$Size, [double]$Stroke)
    $p = [math]::Max(0, [math]::Min(99.99, $Percent))
    if ($p -le 0) { $Path.Data = $null; return }
    $r = ($Size - $Stroke) / 2
    $c = $Size / 2
    $angle = 360 * $p / 100
    $rad = ($angle - 90) * [math]::PI / 180
    $ex = $c + $r * [math]::Cos($rad)
    $ey = $c + $r * [math]::Sin($rad)
    $large = if ($angle -gt 180) { 1 } else { 0 }
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $geo = [string]::Format($inv, 'M {0},{1} A {2},{2} 0 {3} 1 {4},{5}', $c, ($c - $r), $r, $large, $ex, $ey)
    $Path.Data = [System.Windows.Media.Geometry]::Parse($geo)
}

function Set-AstraSpark {
    param($Canvas, $Line, $Data)
    $w = $Canvas.ActualWidth
    $h = $Canvas.ActualHeight
    if ($w -le 0 -or $h -le 0) { return }
    $n = 40
    $step = $w / ($n - 1)
    $pts = New-Object System.Windows.Media.PointCollection
    $offset = $n - $Data.Count
    for ($i = 0; $i -lt $Data.Count; $i++) {
        $x = ($offset + $i) * $step
        $y = $h - 2 - ($Data[$i] / 100) * ($h - 4)
        $pts.Add((New-Object System.Windows.Point($x, $y)))
    }
    $Line.Points = $pts
}

# ---------------- Animações ----------------
function Get-AstraColor {
    param([string]$Hex)
    return [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
}

function New-AstraEase {
    param([string]$Kind = 'Cubic')
    $e = if ($Kind -eq 'Back') { New-Object System.Windows.Media.Animation.BackEase } else { New-Object System.Windows.Media.Animation.CubicEase }
    if ($Kind -eq 'Back') { $e.Amplitude = 0.35 }
    $e.EasingMode = 'EaseOut'
    return $e
}

# Faz o elemento surgir (opacidade + leve subida), com atraso opcional.
# Usa quadros-chave para o elemento ficar invisível durante o atraso e voltar ao normal no fim.
function Start-AstraFadeIn {
    param($El, [int]$DelayMs = 0, [int]$Ms = 280, [double]$Dy = 10, [double]$Dx = 0)
    if (-not $El) { return }
    $kt = { param($ms) [System.Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromMilliseconds($ms)) }
    $op = New-Object System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames
    [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame(0, (& $kt 0))))
    if ($DelayMs -gt 0) { [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame(0, (& $kt $DelayMs)))) }
    [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.EasingDoubleKeyFrame(1, (& $kt ($DelayMs + $Ms)), (New-AstraEase))))
    $op.FillBehavior = 'Stop'
    $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $op)
    if ($Dy -ne 0 -or $Dx -ne 0) {
        $tt = $El.RenderTransform
        if (-not ($tt -is [System.Windows.Media.TranslateTransform]) -or $tt.IsFrozen) {
            $tt = New-Object System.Windows.Media.TranslateTransform
            $El.RenderTransform = $tt
        }
        foreach ($pair in @(@([System.Windows.Media.TranslateTransform]::YProperty, $Dy), @([System.Windows.Media.TranslateTransform]::XProperty, $Dx))) {
            if ($pair[1] -eq 0) { continue }
            $mv = New-Object System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames
            [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame($pair[1], (& $kt 0))))
            if ($DelayMs -gt 0) { [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame($pair[1], (& $kt $DelayMs)))) }
            [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.EasingDoubleKeyFrame(0, (& $kt ($DelayMs + $Ms + 80)), (New-AstraEase))))
            $mv.FillBehavior = 'Stop'
            $tt.BeginAnimation($pair[0], $mv)
        }
    }
}

# Entrada em cascata dos itens visíveis de uma lista
function Start-AstraStagger {
    param($Panel, [int]$Max = 14, [int]$StepMs = 32, [int]$StartMs = 60)
    if (-not $Panel) { return }
    $i = 0
    foreach ($c in $Panel.Children) {
        if ($c.Visibility -ne 'Visible') { continue }
        if ($i -ge $Max) { break }
        Start-AstraFadeIn -El $c -DelayMs ($StartMs + $i * $StepMs) -Ms 300 -Dy 12
        $i++
    }
}

# Barra de progresso que desliza até o novo valor
function Set-AstraBarValue {
    param($Bar, [double]$Value, [int]$Ms = 600)
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation
    $a.To = [math]::Max(0, [math]::Min(100, $Value))
    $a.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds($Ms))
    $a.EasingFunction = New-AstraEase
    $Bar.BeginAnimation([System.Windows.Controls.Primitives.RangeBase]::ValueProperty, $a)
}

# Contagem animada de um número (e do anel, se informado)
function Start-AstraCountUp {
    param($Text, [double]$To, $Arc = $null, [double]$Size = 0, [double]$Stroke = 0, [int]$Ms = 900, [double]$From = 0)
    if (-not $Script:CountUps) { $Script:CountUps = @{} }
    $key = [System.Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($Text)
    $Script:CountUps[$key] = @{ Text = $Text; From = $From; To = $To; Arc = $Arc; Size = $Size; Stroke = $Stroke; Start = [DateTime]::UtcNow; Ms = $Ms }
    if (-not $Script:AnimTimer) {
        $Script:AnimTimer = New-Object System.Windows.Threading.DispatcherTimer
        $Script:AnimTimer.Interval = [TimeSpan]::FromMilliseconds(16)
        $Script:AnimTimer.Add_Tick({ Invoke-AstraAnimTick })
    }
    if (-not $Script:AnimTimer.IsEnabled) { $Script:AnimTimer.Start() }
}

function Invoke-AstraAnimTick {
    $now = [DateTime]::UtcNow
    foreach ($k in @($Script:CountUps.Keys)) {
        $c = $Script:CountUps[$k]
        $t = [math]::Min(1, ($now - $c.Start).TotalMilliseconds / $c.Ms)
        $e = 1 - [math]::Pow(1 - $t, 3)
        $v = $c.From + ($c.To - $c.From) * $e
        $c.Text.Text = [string][int][math]::Round($v)
        if ($c.Arc) { Set-AstraArc $c.Arc $v $c.Size $c.Stroke }
        if ($t -ge 1) { $Script:CountUps.Remove($k) }
    }
    if ($Script:CountUps.Count -eq 0) { $Script:AnimTimer.Stop() }
}

# Linhas: realce suave ao passar o mouse
function Add-AstraRowHover {
    param($Row, [string]$Base = '#131315', [string]$Hover = '#18181B')
    $Row.Background = New-Object System.Windows.Media.SolidColorBrush((Get-AstraColor $Base))
    $Row.Resources['AstraBase'] = $Base
    $Row.Resources['AstraHover'] = $Hover
    $Row.Add_MouseEnter({
        param($s, $e)
        $a = New-Object System.Windows.Media.Animation.ColorAnimation((Get-AstraColor $s.Resources['AstraHover']), (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(140))))
        $s.Background.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $a)
    })
    $Row.Add_MouseLeave({
        param($s, $e)
        $a = New-Object System.Windows.Media.Animation.ColorAnimation((Get-AstraColor $s.Resources['AstraBase']), (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(260))))
        $s.Background.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $a)
    })
}

# Pisca suave (usado no ponto de status enquanto há uma tarefa rodando)
function Set-AstraPulse {
    param($El, [bool]$On)
    if ($On) {
        $a = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0.25, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(650))))
        $a.AutoReverse = $true
        $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $a)
    } else {
        $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
    }
}

# ---------------- Navegação ----------------
function Show-AstraPage {
    param([string]$Page)
    $map = [ordered]@{
        Dashboard = @('PageDashboard', 'Início', 'Resumo do PC e por onde começar', '')
        Diag      = @('PageDiag', 'Verificar problemas', 'O que está errado ou atrasando, por ordem de importância', 'DiagPanel')
        Tweaks    = @('PageTweaks', 'Ajustes do Windows', 'Ligue o que quiser e clique em Aplicar. Tudo tem desfazer.', 'TweaksPanel')
        Clean     = @('PageClean', 'Limpar espaço', 'Apaga temporários e caches. Nada pessoal é tocado.', 'CleanGrid')
        Programs  = @('PagePrograms', 'Meus programas', 'Atualizar, instalar, desinstalar e tirar apps de fábrica', 'ProgPanel')
        Downloads = @('PageDownloads', 'Baixar programas', 'Direto da fonte oficial, com a assinatura conferida', 'DlPanel')
        Game      = @('PageGame', 'Jogos: FPS e lag', 'Mais FPS e menos lag. Comece pelo botão verde.', 'GamePanel')
        Monitor   = @('PageMonitor', 'O que está pesando', 'O que usa processador, memória e disco agora', 'ProcPanel')
        Startup   = @('PageStartup', 'Programas ao ligar', 'O que abre junto com o Windows. Menos = liga mais rápido.', 'StartupPanel')
        Tools     = @('PageTools', 'Ferramentas', 'Consertos de 1 clique e testes, por assunto', 'ToolsPanel')
        Fixs      = @('PageFixs', 'FIXS', 'Conserta jogos que não abrem. A começar pelo Minecraft Bedrock.', 'FixsPanel')
        Compat    = @('PageCompat', 'Compatibilidade', 'Anti-cheat, TPM, Secure Boot e Windows 11, item por item', 'CompatPanel')
        History   = @('PageHistory', 'Desfazer mudanças', 'Desfaça qualquer mudança e volte como era', 'HistoryPanel')
        Risk      = @('PageRisk', 'Avançado (cuidado)', 'Trocam segurança por desempenho. Leia os avisos.', 'RiskPanel')
    }
    $changed = $Script:CurrentPage -ne $Page
    $Script:CurrentPage = $Page
    foreach ($k in $map.Keys) {
        $Script:UI[$map[$k][0]].Visibility = if ($k -eq $Page) { 'Visible' } else { 'Collapsed' }
    }
    $Script:UI['PageTitle'].Text = $map[$Page][1]
    $Script:UI['PageSubtitle'].Text = $map[$Page][2]
    $nav = $Script:UI["Nav$Page"]
    if (-not $nav.IsChecked) { $nav.IsChecked = $true }
    if ($changed) {
        Start-AstraFadeIn -El $Script:UI['PageTitle'] -Ms 260 -Dy 0 -Dx -10
        Start-AstraFadeIn -El $Script:UI['PageSubtitle'] -DelayMs 50 -Ms 260 -Dy 0 -Dx -10
        $pg = $Script:UI[$map[$Page][0]]
        Start-AstraFadeIn -El $pg -Ms 240 -Dy 0
        if ($map[$Page][3]) { Start-AstraStagger $Script:UI[$map[$Page][3]] }
        elseif ($pg.Content -is [System.Windows.Controls.Panel]) { Start-AstraStagger $pg.Content -Max 8 -StepMs 45 }
    }
    if ($Page -eq 'Diag' -and -not $Script:DiagRan -and -not $Script:Job) { Start-AstraDiag }
    if ($Page -eq 'Startup' -and -not $Script:StartupLoaded -and -not $Script:Job) { Start-AstraStartupLoad }
    if ($Page -eq 'Programs' -and -not $Script:ProgInit) { $Script:ProgInit = $true; Set-AstraProgTab $Script:ProgTab }
    $Script:Sync.ProcOn = ($Page -eq 'Monitor')
    if ($Page -eq 'Monitor') { Start-AstraProcMonitor; $Script:ProcSeen = $null }
    if ($Page -eq 'Compat' -and -not $Script:CompatLoading -and -not $Script:Job) { Start-AstraCompatCheck }
    if ($Page -eq 'Fixs' -and -not $Script:FixsData -and -not $Script:FixsLoading -and -not $Script:Job) { Start-AstraBedrockCheck }
    if ($Page -eq 'Game' -and -not $Script:GameData -and -not $Script:GameLoading -and -not $Script:Job) { Start-AstraGameCheck }
    if ($Page -eq 'Downloads') {
        Build-AstraDlFilters
        if ($changed) { Show-AstraDlList }
        Update-AstraDlQueue -Force
        if (-not $Script:DlData -and $Script:BadgeJob) { $Script:DlLoading = $true; Show-AstraDlList }
        elseif (-not $Script:DlData -and -not $Script:DlLoading -and -not $Script:Job) { Start-AstraDlScan }
    }
}

# ---------------- Preferências ----------------
function Get-AstraUiSettings {
    $p = Join-Path (Get-AstraDataPath) 'settings.json'
    try { if (Test-Path -LiteralPath $p) { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } } catch { }
    return $null
}

function Save-AstraUiSettings {
    $p = Join-Path (Get-AstraDataPath) 'settings.json'
    try { (@{ restorePoint = [bool]$Script:RestorePref } | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8 } catch { }
}

# ---------------- Diálogo ----------------
function Show-AstraDialog {
    param([string]$Title, [string]$Text, [string]$OkText = 'Confirmar', [int]$Glyph = 0xE945, $Action = $null, [switch]$Info)
    $Script:DialogAction = $Action
    $Script:UI['DialogTitle'].Text = $Title
    $Script:UI['DialogText'].Text = $Text
    $Script:UI['DialogIcon'].Text = [string][char]$Glyph
    $Script:UI['DialogOk'].Content = $OkText
    $Script:UI['DialogCancel'].Visibility = if ($Info) { 'Collapsed' } else { 'Visible' }
    $wantsRp = $Action -and ($Action -is [hashtable]) -and $Action.ContainsKey('RestorePoint') -and (@($Action.Ids) + @($Action.ApplyIds) | Where-Object { $_ }).Count -gt 0
    $Script:UI['DialogRestoreBox'].Visibility = if ($wantsRp) { 'Visible' } else { 'Collapsed' }
    if ($wantsRp) { $Script:UI['DialogRestore'].IsChecked = [bool]$Script:RestorePref }
    $Script:UI['DialogOverlay'].Visibility = 'Visible'
    Start-AstraFadeIn -El $Script:UI['DialogOverlay'] -Ms 180 -Dy 0
    $sc = $Script:UI['DialogCard'].RenderTransform
    $pop = New-Object System.Windows.Media.Animation.DoubleAnimation(0.92, 1, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(300))))
    $pop.EasingFunction = New-AstraEase 'Back'
    $sc.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $pop)
    $sc.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $pop)
}

function Invoke-AstraDialogAction {
    param($Action)
    # Modo anti-cheat: não deixa aplicar o que pode bloquear Valorant/FACEIT
    if ($Action.Kind -in 'apply', 'changes' -and (Get-AstraAntiCheatMode)) {
        $bad = @($Script:AllTweaks | Where-Object { $_.anticheat } | ForEach-Object { $_.id })
        $key = if ($Action.Kind -eq 'apply') { 'Ids' } else { 'ApplyIds' }
        $blocked = @(@($Action[$key]) | Where-Object { $bad -contains $_ })
        if ($blocked.Count) {
            $Action[$key] = @(@($Action[$key]) | Where-Object { $bad -notcontains $_ })
            $names = (@($Script:AllTweaks | Where-Object { $blocked -contains $_.id } | ForEach-Object { $_.name }) -join ', ')
            Show-AstraDialog -Info -Glyph 0xE72E -OkText 'Entendi' -Title 'Bloqueado pela Compatibilidade' -Text "Não apliquei: $names. Isso pode impedir o Valorant, o LoL ou o FACEIT de abrir. Para aplicar mesmo assim, desligue a proteção na página Compatibilidade."
            if (@($Action[$key]).Count -eq 0 -and ($Action.Kind -eq 'apply' -or @($Action.UndoIds).Count -eq 0)) { Start-AstraStatusRefresh; return }
        }
    }
    switch ($Action.Kind) {
        'apply' {
            $Script:DiagStale = $true
            $Script:NeedsReboot = @($Script:AllTweaks | Where-Object { $Action.Ids -contains $_.id -and $_.reboot }).Count -gt 0
            Start-AstraJob -Code $Script:JobApply -Arguments @([string[]]$Action.Ids, [bool]$Action.RestorePoint) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
                if ($Script:NeedsReboot) {
                    Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie quando puder' -Text 'Algumas otimizações só terão efeito completo depois de reiniciar o computador.'
                }
            }
        }
        'changes' {
            $Script:DiagStale = $true
            $Script:NeedsReboot = @($Script:AllTweaks | Where-Object { (@($Action.ApplyIds) + @($Action.UndoIds)) -contains $_.id -and $_.reboot }).Count -gt 0
            Start-AstraJob -Code $Script:JobChanges -Arguments @([string[]]$Action.ApplyIds, [string[]]$Action.UndoIds, [bool]$Action.RestorePoint) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
                if ($Script:NeedsReboot) {
                    Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie quando puder' -Text 'Algumas alterações só terão efeito completo depois de reiniciar o computador.'
                }
            }
        }
        'tool' {
            Start-AstraJob -Code $Script:JobTool -Arguments @(, [string]$Action.Id) -OnComplete {
                param($r)
                $msg = if ($r) { [string]$r } else { 'Concluído. Veja os detalhes em Atividade.' }
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Ferramenta concluída' -Text $msg
            }
        }
        'winget' {
            $Script:WingetUpgrade = [bool]$Action.Upgrade
            Start-AstraJob -Code $Script:JobWingetRun -Arguments @([string[]]$Action.Ids, [bool]$Action.Upgrade) -OnComplete {
                param($r)
                $ok = if ($r) { $r['Ok'] } else { 0 }; $fail = if ($r) { $r['Fail'] } else { 0 }
                $msg = "$ok concluído(s)."
                if ($fail) { $msg += " $fail com problema: veja os detalhes em Atividade (às vezes o programa estava aberto ou pede instalação manual)." }
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title $(if ($Script:WingetUpgrade) { 'Atualização concluída' } else { 'Instalação concluída' }) -Text $msg
                if ($Script:WingetUpgrade) { $Script:ProgData['update'] = $null; Start-AstraProgScan 'update' }
                elseif ($Script:ProgTab -eq 'runtimes') { Start-AstraProgScan 'runtimes' }
                else { foreach ($t in $Script:ProgToggles) { $t.IsChecked = $false }; Update-AstraProgSelection }
            }
        }
        'bloat' {
            Start-AstraJob -Code $Script:JobBloatRemove -Arguments @(, [string[]]$Action.Pkgs) -OnComplete {
                param($r)
                if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Apps removidos' -Text "$($r['Ok']) app(s) removido(s)$(if ($r['Fail']) { ", $($r['Fail']) com problema (veja Atividade)" }). Se sentir falta de algum, reinstale pela Microsoft Store." }
                Start-AstraProgScan 'bloat'
            }
        }
        'uninstall' {
            $Script:UninstallProg = $Action.Program
            Start-AstraJob -Code $Script:JobUninstall -Arguments @(, $Action.Program) -OnComplete {
                param($r)
                if (-not $r -or -not $r['Ran']) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível desinstalar' -Text 'O desinstalador não abriu. Veja os detalhes em Atividade.'; return }
                $left = @($r['Left'])
                if ($left.Count -gt 0) { Show-AstraLeftovers $Script:UninstallProg $left }
                else { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nenhum resto encontrado' -Text "Não sobrou nada de $($Script:UninstallProg.Name) nas pastas e no registro."; Start-AstraProgScan 'installed' }
            }
        }
        'wingetinstall' {
            Start-AstraJob -Code $Script:JobWingetInstall -OnComplete {
                param($r)
                $Script:WingetState = Test-AstraWinget
                if ($Script:WingetState.State -eq 'ok') {
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'winget pronto' -Text $(if ($r) { [string]$r } else { "winget $($Script:WingetState.Version) funcionando." })
                } else {
                    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade. Se o pacote foi instalado, reinicie o PC e abra a aba Programas de novo.'
                }
                Set-AstraProgTab $Script:ProgTab
            }
        }
        'bench' {
            Start-AstraJob -Code $Script:JobBench -OnComplete {
                param($r)
                if ($r) { Update-AstraBenchTable @($r['History']) }
            }
        }
        'benchreset' { Clear-AstraBenchHistory; Update-AstraBenchTable @() }
        'custom' { & $Action.Run $Action }
        'queue' {
            $names = @{}
            foreach ($u in @($Script:ProgData['update']) + @($Script:ProgData['search']) + @(Get-AstraWingetCatalog)) { if ($u -and $u.Id) { $names[$u.Id] = $u.Name } }
            foreach ($id in @($Action.Ids)) { [void](Add-AstraDownload -Item @{ Key = $id; Name = $(if ($names.ContainsKey($id)) { $names[$id] } else { $id }); Method = 'winget'; Winget = $id; Cat = 'Programas' } -Upgrade:([bool]$Action.Upgrade)) }
            foreach ($t in $Script:ProgToggles) { $t.IsChecked = $false }
            Update-AstraProgSelection
            Show-AstraPage 'Downloads'
        }
        'wuinstall' {
            Start-AstraJob -Code $Script:JobWuInstall -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                param($r)
                if ($r) {
                    $t = "$($r['Ok']) atualização(ões) instalada(s)$(if ($r['Fail']) { ", $($r['Fail']) com problema (veja Atividade)" })."
                    if ($r['Reboot']) { $t += ' Reinicie o PC para terminar.' }
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Windows Update' -Text $t
                } else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
                $Script:ProgData['wu'] = $null
                Start-AstraProgScan 'wu'
            }
        }
        'dnsset' {
            Start-AstraJob -Code $Script:JobDnsSet -Arguments @(, [string[]]$Action.Servers) -OnComplete { param($r) Show-AstraDnsResult $r }
        }
        'undo' {
            $Script:DiagStale = $true
            Start-AstraJob -Code $Script:JobUndo -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
            }
        }
        'clean' {
            Start-AstraJob -Code $Script:JobClean -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                param($r)
                if ($r) {
                    $Script:UI['CleanTotal'].Text = "$(Format-AstraSize ([int64]$r['Freed'])) liberados"
                    $Script:UI['CleanSub'].Text = 'Limpeza concluída. Clique em Analisar para ver o que sobrou.'
                    Update-AstraStatsView $r['Stats']
                }
                foreach ($id in @($Script:CleanItems.Keys)) { $Script:CleanItems[$id].Size.Text = '—'; $Script:CleanItems[$id].Bytes = -1 }
            }
        }
    }
}

# ---------------- Otimizações ----------------
function Get-AstraTone {
    param([string]$Tone)
    switch ($Tone) {
        'problem' { return @{ Bg = '#0F1830'; Hover = '#13203F'; Border = '#1E3363' } }
        'improve' { return @{ Bg = '#111522'; Hover = '#161C2E'; Border = '#1C2438' } }
        'risk'    { return @{ Bg = '#141012'; Hover = '#1B1416'; Border = '#3A2A2C' } }
    }
    return @{ Bg = '#131315'; Hover = '#18181B'; Border = '#1C1C1F' }
}

function New-AstraRow {
    param([string]$Tone = 'normal')
    $c = Get-AstraTone $Tone
    $row = New-Object System.Windows.Controls.Border
    $row.BorderBrush = New-AstraBrush $c.Border
    $row.BorderThickness = New-AstraThickness 1 1 1 1
    $row.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $row.Padding = New-AstraThickness 18 12 18 12
    $row.Margin = New-AstraThickness 0 0 0 6
    Add-AstraRowHover $row $c.Bg $c.Hover
    return $row
}

# Selo vermelho com "!" para destacar problemas e riscos
function New-AstraAlertBadge {
    param([double]$Size = 26)
    $b = New-Object System.Windows.Controls.Border
    $b.Width = $Size; $b.Height = $Size
    $b.CornerRadius = New-Object System.Windows.CornerRadius($Size / 2)
    $b.Background = New-AstraBrush '#DC2626'
    $b.VerticalAlignment = 'Top'
    $b.Margin = New-AstraThickness 0 1 14 0
    $t = New-AstraText -Text '!' -Size ($Size * 0.58) -Color '#FFFFFF' -Bold
    $t.FontWeight = [System.Windows.FontWeights]::Black
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    return $b
}

# Selo pequeno (pílula) para o card de otimização: fundo levemente tingido + texto colorido.
function New-AstraMetaPill {
    param([string]$Text, [string]$Fg, [string]$Bg = '#1A1A1D')
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $b.Padding = New-AstraThickness 8 2 8 3
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.Background = New-AstraBrush $Bg
    $t = New-AstraText -Text $Text -Size 11 -Bold -Color $Fg
    $b.Child = $t
    return @{ Border = $b; Text = $t }
}

# Ícone (Segoe MDL2) por categoria, para dar identidade visual a cada card.
function Get-AstraCategoryGlyph {
    param([string]$Cat)
    switch ($Cat) {
        'Desempenho' { return 0xE945 }
        'Jogos' { return 0xE7FC }
        'Sistema' { return 0xE770 }
        'Privacidade' { return 0xE72E }
        'Interface' { return 0xE790 }
        'Rede' { return 0xE774 }
        'Cuidado' { return 0xE7BA }
        default { return 0xE713 }
    }
}

function New-AstraTweakRow {
    param($T, [switch]$Risk)
    $tone = 'normal'
    $row = New-AstraRow -Tone $tone
    $row.Cursor = [System.Windows.Input.Cursors]::Hand
    $row.Padding = if ($Script:Density -eq 'compact') { New-AstraThickness 16 8 16 8 } else { New-AstraThickness 18 12 18 12 }

    # Barra de destaque à esquerda: verde = ativo, âmbar = vai mudar, invisível = normal.
    $outer = New-AstraGrid @('auto', '1')
    $accent = New-Object System.Windows.Controls.Border
    $accent.Width = 3
    $accent.CornerRadius = New-Object System.Windows.CornerRadius(2)
    $accent.Margin = New-AstraThickness 0 0 14 0
    $accent.VerticalAlignment = 'Stretch'
    $accent.Background = New-AstraBrush '#00000000'
    [System.Windows.Controls.Grid]::SetColumn($accent, 0)
    [void]$outer.Children.Add($accent)

    $g = New-AstraGrid @('auto', '1', 'auto')
    [System.Windows.Controls.Grid]::SetColumn($g, 1)
    $ic = New-AstraIconTile -Glyph (Get-AstraCategoryGlyph $T.category) -Color $(if ($Risk) { '#D1A0A0' } else { '#A1A1AA' }) -Size 34
    $ic.VerticalAlignment = 'Center'
    $ic.Margin = New-AstraThickness 0 0 14 0
    [System.Windows.Controls.Grid]::SetColumn($ic, 0)
    [void]$g.Children.Add($ic)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    $line = New-Object System.Windows.Controls.WrapPanel
    $nm = New-AstraText -Text $T.name -Size 14 -Bold
    $nm.VerticalAlignment = 'Center'
    [void]$line.Children.Add($nm)
    if ($T.risk -ne 'Baixo') { [void]$line.Children.Add((New-AstraMetaPill -Text "Risco $($T.risk.ToLower())" -Fg '#FBBF24').Border) }
    if ($T.reboot) { [void]$line.Children.Add((New-AstraMetaPill -Text 'Requer reinício' -Fg '#93C5FD').Border) }
    # Pílula de estado (Ativo / Será ligada / Será desligada)
    $pill = New-AstraMetaPill -Text '' -Fg '#4ADE80' -Bg '#13251A'
    $pill.Border.Visibility = 'Collapsed'
    [void]$line.Children.Add($pill.Border)
    [void]$mid.Children.Add($line)
    $desc = New-AstraText -Text $T.description -Size 12 -Color '#8A8A93' -Wrap
    $desc.Margin = New-AstraThickness 0 4 0 0
    if (-not $Risk) {
        $desc.MaxHeight = 36
        $desc.TextTrimming = 'WordEllipsis'
        $desc.ToolTip = $T.description
    }
    [void]$mid.Children.Add($desc)
    $axis = New-AstraTweakAxisPanel $T.id
    [void]$mid.Children.Add($axis)
    if ($Risk -and $T.danger) {
        $dg = New-AstraText -Text ("Atenção: " + $T.danger) -Size 12 -Color '#A1A1AA' -Wrap
        $dg.Margin = New-AstraThickness 0 6 0 0
        [void]$mid.Children.Add($dg)
    }
    if ($Script:Density -eq 'compact') { $desc.Visibility = 'Collapsed'; $axis.Visibility = 'Collapsed' }
    [void]$g.Children.Add($mid)

    $tg = New-AstraToggle
    $tg.Tag = $T.id
    $tg.Add_Click({ param($s, $e) Set-AstraPendingFromToggle $s })
    [System.Windows.Controls.Grid]::SetColumn($tg, 2)
    [void]$g.Children.Add($tg)
    [void]$outer.Children.Add($g)
    $row.Child = $outer
    $row.Tag = $tg
    $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Set-AstraPendingFromToggle $s.Tag })
    $Script:TweakItems[$T.id] = @{ Row = $row; Toggle = $tg; State = @{ Pill = $pill.Border; Text = $pill.Text; Accent = $accent }; Desc = $desc; Axis = $axis; Tweak = $T; Risk = [bool]$Risk; Border = (Get-AstraTone $tone).Border; Search = ("$($T.name) $($T.description) $($T.category)").ToLowerInvariant() }
    return $row
}

# Alterna a densidade dos cards de otimização (normal x compacto).
function Set-AstraDensity {
    param([string]$Mode)
    $Script:Density = $Mode
    $compact = $Mode -eq 'compact'
    foreach ($it in $Script:TweakItems.Values) {
        $it.Row.Padding = if ($compact) { New-AstraThickness 16 8 16 8 } else { New-AstraThickness 18 12 18 12 }
        if ($it.Desc) { $it.Desc.Visibility = if ($compact) { 'Collapsed' } else { 'Visible' } }
        if ($it.Axis) { $it.Axis.Visibility = if ($compact) { 'Collapsed' } else { 'Visible' } }
    }
    if ($Script:UI['BtnDensity']) { $Script:UI['BtnDensity'].Style = $Script:Window.FindResource($(if ($compact) { 'ChipOn' } else { 'Chip' })) }
}

function Build-AstraTweakList {
    $Script:TweakItems = @{}
    $Script:Pending = @{}
    $Script:Sections = New-Object System.Collections.Generic.List[object]
    $panel = $Script:UI['TweaksPanel']
    $panel.Children.Clear()
    foreach ($cat in $Script:Categories) {
        $items = @($Script:Tweaks | Where-Object { $_.category -eq $cat })
        if ($items.Count -eq 0) { continue }
        $header = New-Object System.Windows.Controls.DockPanel
        $header.Margin = New-AstraThickness 4 14 4 8
        $hc = New-AstraText -Text '' -Size 12 -Color '#55555C'
        $hc.VerticalAlignment = 'Center'
        [System.Windows.Controls.DockPanel]::SetDock($hc, 'Right')
        [void]$header.Children.Add($hc)
        [void]$header.Children.Add((New-AstraText -Text $cat -Size 15 -Bold))
        $list = New-Object System.Windows.Controls.StackPanel
        [void]$panel.Children.Add($header)
        [void]$panel.Children.Add($list)
        $Script:Sections.Add(@{ Header = $header; List = $list; Count = $hc; Ids = @($items | ForEach-Object { $_.id }) })
        foreach ($t in $items) { [void]$list.Children.Add((New-AstraTweakRow $t)) }
    }
    # Lista plana (modo "Mais desempenho"): os cards ficam aqui, ordenados pelo ganho, com os títulos de categoria escondidos.
    $fh = New-Object System.Windows.Controls.DockPanel
    $fh.Margin = New-AstraThickness 4 4 4 8
    $fh.Visibility = 'Collapsed'
    $fc = New-AstraText -Text '' -Size 12 -Color '#55555C'
    $fc.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($fc, 'Right')
    [void]$fh.Children.Add($fc)
    [void]$fh.Children.Add((New-AstraText -Text 'Do que mais acelera para o que menos acelera' -Size 15 -Bold))
    $fl = New-Object System.Windows.Controls.StackPanel
    $fl.Visibility = 'Collapsed'
    [void]$panel.Children.Add($fh)
    [void]$panel.Children.Add($fl)
    $Script:TweakFlatHeader = $fh; $Script:TweakFlatList = $fl; $Script:TweakFlatCount = $fc
    # Estado vazio (busca/filtro sem resultado)
    $empty = New-Object System.Windows.Controls.StackPanel
    $empty.HorizontalAlignment = 'Center'
    $empty.Margin = New-AstraThickness 0 48 0 0
    $empty.Visibility = 'Collapsed'
    $ei = New-AstraText -Text ([string][char]0xE721) -Size 30 -Color '#3A3A41'
    $ei.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $ei.HorizontalAlignment = 'Center'
    [void]$empty.Children.Add($ei)
    $et = New-AstraText -Text 'Nenhuma otimização encontrada' -Size 14 -Bold
    $et.HorizontalAlignment = 'Center'; $et.Margin = New-AstraThickness 0 10 0 0
    [void]$empty.Children.Add($et)
    $es = New-AstraText -Text 'Tente outra palavra na busca ou troque o filtro de categoria.' -Size 12 -Color '#8A8A93'
    $es.HorizontalAlignment = 'Center'; $es.Margin = New-AstraThickness 0 4 0 0
    [void]$empty.Children.Add($es)
    [void]$panel.Children.Add($empty)
    $Script:TweakEmpty = $empty
    $Script:TweakFlatIds = @($Script:Tweaks | Where-Object { $_.category -in $Script:Categories } | Sort-Object @{ Expression = { (Get-AstraTweakAxes $_.id).Perf }; Descending = $true }, @{ Expression = { $_.name } } | ForEach-Object { $_.id })
    $rp = $Script:UI['RiskPanel']
    $rp.Children.Clear()
    foreach ($t in @($Script:RiskTweaks)) { [void]$rp.Children.Add((New-AstraTweakRow $t -Risk)) }
    Update-AstraTweakLayout
    Update-AstraPendingSummary
}

# Alterna entre agrupar por categoria e ordenar pelo ganho de desempenho, movendo os cards de painel.
function Set-AstraTweakSort {
    param([string]$Mode)
    if ($Mode -eq $Script:TweakSort) { return }
    $Script:TweakSort = $Mode
    if ($Mode -eq 'perf') {
        foreach ($sec in $Script:Sections) { $sec.Header.Visibility = 'Collapsed'; $sec.List.Visibility = 'Collapsed' }
        $Script:TweakFlatList.Children.Clear()
        foreach ($id in $Script:TweakFlatIds) {
            $row = $Script:TweakItems[$id].Row
            if ($row.Parent -and $row.Parent.Children) { [void]$row.Parent.Children.Remove($row) }
            [void]$Script:TweakFlatList.Children.Add($row)
        }
        $Script:TweakFlatHeader.Visibility = 'Visible'; $Script:TweakFlatList.Visibility = 'Visible'
    } else {
        $Script:TweakFlatList.Children.Clear()
        foreach ($sec in $Script:Sections) {
            foreach ($id in $sec.Ids) {
                $row = $Script:TweakItems[$id].Row
                if ($row.Parent -and $row.Parent.Children) { [void]$row.Parent.Children.Remove($row) }
                [void]$sec.List.Children.Add($row)
            }
        }
        $Script:TweakFlatHeader.Visibility = 'Collapsed'; $Script:TweakFlatList.Visibility = 'Collapsed'
    }
    Update-AstraSortStyles
    Update-AstraTweakLayout
}

function Update-AstraSortStyles {
    if (-not $Script:UI['BtnSortDefault']) { return }
    $Script:UI['BtnSortDefault'].Style = $Script:Window.FindResource($(if ($Script:TweakSort -eq 'perf') { 'Chip' } else { 'ChipOn' }))
    $Script:UI['BtnSortPerf'].Style = $Script:Window.FindResource($(if ($Script:TweakSort -eq 'perf') { 'ChipOn' } else { 'Chip' }))
}

function Update-AstraRowVisual {
    param([string]$Id)
    $it = $Script:TweakItems[$Id]
    $st = $it.State
    if ($Script:Pending.ContainsKey($Id)) {
        $it.Row.BorderBrush = New-AstraBrush '#8A8A93'
        $st.Accent.Background = New-AstraBrush '#FBBF24'
        $st.Pill.Background = New-AstraBrush '#2A2411'
        $st.Pill.Visibility = 'Visible'
        $st.Text.Text = if ($Script:Pending[$Id]) { 'Será ligada' } else { 'Será desligada' }
        $st.Text.Foreground = New-AstraBrush '#FBBF24'
    } elseif ([bool]($Script:LastStatus -and $Script:LastStatus[$Id])) {
        $it.Row.BorderBrush = New-AstraBrush '#24352A'
        $st.Accent.Background = New-AstraBrush '#4ADE80'
        $st.Pill.Background = New-AstraBrush '#13251A'
        $st.Pill.Visibility = 'Visible'
        $st.Text.Text = 'Ativo'
        $st.Text.Foreground = New-AstraBrush '#4ADE80'
    } else {
        $it.Row.BorderBrush = New-AstraBrush $it.Border
        $st.Accent.Background = New-AstraBrush '#00000000'
        $st.Pill.Visibility = 'Collapsed'
    }
}

function Update-AstraPendingSummary {
    if (-not $Script:Pending) { $Script:Pending = @{} }
    $on = @($Script:Pending.Keys | Where-Object { $Script:Pending[$_] }).Count
    $off = $Script:Pending.Count - $on
    if ($Script:Pending.Count -eq 0) {
        $txt = 'Nenhuma alteração'
        $Script:UI['SelHint'].Text = 'Interruptor ligado = otimização ativa. Mude o que quiser e clique em Aplicar.'
    } else {
        $parts = @()
        if ($on) { $parts += "$on para ligar" }
        if ($off) { $parts += "$off para desligar" }
        $txt = ($parts -join ' e ')
        $Script:UI['SelHint'].Text = 'Desligar desfaz a otimização e volta ao estado anterior do seu PC.'
    }
    $Script:UI['SelCount'].Text = $txt
    $Script:UI['RiskSelCount'].Text = $txt
    $selBrush = New-AstraBrush $(if ($Script:Pending.Count -gt 0) { '#FBBF24' } else { '#F4F4F5' })
    $Script:UI['SelCount'].Foreground = $selBrush
    $Script:UI['RiskSelCount'].Foreground = $selBrush
    $vis = if ($Script:Pending.Count -gt 0) { 'Visible' } else { 'Collapsed' }
    $Script:UI['BtnDiscard'].Visibility = $vis
    $Script:UI['BtnRiskDiscard'].Visibility = $vis
    $en = ($Script:Pending.Count -gt 0) -and -not $Script:Job
    $Script:UI['BtnApply'].IsEnabled = $en
    $Script:UI['BtnRiskApply'].IsEnabled = $en
}

function Invoke-AstraApplyPending {
    $apply = @($Script:Pending.Keys | Where-Object { $Script:Pending[$_] })
    $undo = @($Script:Pending.Keys | Where-Object { -not $Script:Pending[$_] })
    if (($apply.Count + $undo.Count) -eq 0) { return }
    $rp = [bool]$Script:RestorePref
    $parts = @()
    if ($apply.Count) { $parts += "ligar $($apply.Count)" }
    if ($undo.Count) { $parts += "desligar $($undo.Count)" }
    $risky = @($apply | Where-Object { $Script:TweakItems[$_].Risk } | ForEach-Object { $Script:TweakItems[$_].Tweak.name })
    $txt = 'O estado atual de cada item é salvo antes, para você poder voltar depois.'
    if ($undo.Count) { $txt += ' Desligar restaura o valor que existia antes no seu PC.' }
    $glyph = 0xE945
    if ($risky.Count) {
        $txt = "Atenção: você vai ligar opções que reduzem a segurança do PC ($($risky -join '; ')). " + $txt
        $glyph = 0xE7BA
    }
    $title = ($parts -join ' e ')
    $title = $title.Substring(0, 1).ToUpper() + $title.Substring(1)
    Show-AstraDialog -Title "$title item(ns)?" -OkText 'Aplicar' -Glyph $glyph -Text $txt -Action @{ Kind = 'changes'; ApplyIds = $apply; UndoIds = $undo; RestorePoint = $rp }
}

function Clear-AstraPending {
    foreach ($id in @($Script:Pending.Keys)) {
        $Script:TweakItems[$id].Toggle.IsChecked = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
    }
    $Script:Pending = @{}
    foreach ($id in $Script:TweakItems.Keys) { Update-AstraRowVisual $id }
    Update-AstraPendingSummary
}

function Show-AstraDiagResult {
    param($R)
    $Script:DiagRan = $true
    Update-AstraTweakStatus $R['Status']
    $findings = @($R['Findings'])
    $okList = @($R['Ok'])
    $Script:LastHealth = [int]$R['Score']
    Update-AstraScore

    $groups = @(
        @{ Label = 'Problemas encontrados'; Sub = 'Configurações que estão prejudicando o PC ou riscos importantes. Marque o que quiser corrigir.'; Items = @($findings | Where-Object { $_.Harmful -or $_.Severity -eq 'alta' }); Open = $true; Tone = 'problem'; Alert = $true }
        @{ Label = 'Melhorias recomendadas'; Sub = 'Ajustes que fazem diferença para este PC.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'media' }); Open = $true; Tone = 'improve'; Alert = $false }
        @{ Label = 'Opcionais'; Sub = 'Ganhos pequenos ou que dependem do seu uso.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'baixa' }); Open = $false; Tone = 'normal'; Alert = $false }
        @{ Label = 'Para saber'; Sub = 'Informações sobre o seu PC que não dependem do Astra.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'info' }); Open = $true; Tone = 'normal'; Alert = $false }
    )
    $prob = $groups[0].Items.Count
    $rec = $groups[1].Items.Count
    $Script:LastFindings = $findings
    if ($prob -gt 0) { Set-AstraNavBadge 'Diag' ([string]$prob) -Bg '#7F1D1D' -Fg '#FECACA' -Tip "$prob problema(s) e $rec melhoria(s)" }
    elseif ($rec -gt 0) { Set-AstraNavBadge 'Diag' ([string]$rec) -Tip "$rec melhoria(s) recomendada(s)" }
    else { Set-AstraNavBadge 'Diag' '' }
    if ($findings.Count -eq 0) {
        $Script:UI['DiagTitle'].Text = 'Tudo certo com o seu PC'
        $Script:UI['DiagSub'].Text = "Nada para corrigir. Análise feita às $($R['Time'])."
    } else {
        $p1 = if ($prob -eq 1) { '1 problema' } else { "$prob problemas" }
        $p2 = if ($rec -eq 1) { '1 melhoria' } else { "$rec melhorias" }
        $Script:UI['DiagTitle'].Text = "Encontramos $p1 e $p2"
        $Script:UI['DiagSub'].Text = 'Nada vem marcado: ligue o que você quer corrigir e clique em Corrigir selecionados. Tudo pode ser desfeito em Desfazer mudanças.'
    }

    $facts = $Script:UI['DiagFacts']
    $facts.Children.Clear()
    foreach ($k in $R['Facts'].Keys) {
        $b = New-Object System.Windows.Controls.Border
        $b.Background = New-AstraBrush '#111522'
        $b.BorderBrush = New-AstraBrush '#1C2438'
        $b.BorderThickness = New-AstraThickness 1 1 1 1
        $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
        $b.Padding = New-AstraThickness 12 7 12 8
        $b.Margin = New-AstraThickness 0 0 8 8
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-AstraText -Text ([string]$k).ToUpper() -Size 10 -Color '#6B7FA8' -Bold))
        [void]$sp.Children.Add((New-AstraText -Text ([string]$R['Facts'][$k]) -Size 12 -Color '#D4D4D8'))
        $b.Child = $sp
        [void]$facts.Children.Add($b)
    }

    $panel = $Script:UI['DiagPanel']
    $panel.Children.Clear()
    $Script:DiagChecks = @{}
    $Script:DiagButtons = @()
    foreach ($grp in $groups) {
        if ($grp.Items.Count -eq 0) { continue }
        $list = New-Object System.Windows.Controls.StackPanel
        $list.Visibility = if ($grp.Open) { 'Visible' } else { 'Collapsed' }
        $groupToggles = New-Object System.Collections.Generic.List[object]
        $hasT = @($grp.Items | Where-Object { $_.Action -eq 'tweak' }).Count -gt 0
        $hdr = if ($hasT) { New-AstraGroupHeader -Label $grp.Label -Sub $grp.Sub -Count $grp.Items.Count -Body $list -Open $grp.Open -Alert $grp.Alert -Toggles $groupToggles }
               else { New-AstraGroupHeader -Label $grp.Label -Sub $grp.Sub -Count $grp.Items.Count -Body $list -Open $grp.Open -Alert $grp.Alert }
        [void]$panel.Children.Add($hdr)
        foreach ($fd in $grp.Items) {
            $row = New-AstraRow -Tone $grp.Tone
            $g = New-AstraGrid @('auto', '1', 'auto')
            if ($grp.Alert) { [void]$g.Children.Add((New-AstraAlertBadge 24)) }
            $mid = New-Object System.Windows.Controls.StackPanel
            [System.Windows.Controls.Grid]::SetColumn($mid, 1)
            [void]$mid.Children.Add((New-AstraText -Text $fd.Title -Size 14 -Bold -Wrap))
            $rs = New-AstraText -Text $fd.Reason -Size 12 -Color $(if ($grp.Tone -eq 'normal') { '#8A8A93' } else { '#9AA6C0' }) -Wrap
            $rs.Margin = New-AstraThickness 0 3 0 0
            [void]$mid.Children.Add($rs)
            $detail = New-Object System.Windows.Controls.StackPanel
            $detail.Visibility = 'Collapsed'
            $detail.Margin = New-AstraThickness 0 10 0 0
            [void]$mid.Children.Add($detail)
            [void]$g.Children.Add($mid)
            if ($fd.Action -eq 'tweak') {
                $tg = New-AstraToggle
                $tg.IsChecked = $false
                $tg.Tag = $fd.Target
                $tg.Add_Click({ Update-AstraDiagSelection })
                [System.Windows.Controls.Grid]::SetColumn($tg, 2)
                [void]$g.Children.Add($tg)
                $Script:DiagChecks[$fd.Target] = $tg
                $groupToggles.Add($tg)
                $row.Cursor = [System.Windows.Input.Cursors]::Hand
                $row.Tag = $tg
                $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Update-AstraDiagSelection })
            } elseif ($fd.Action -ne 'none') {
                $btn = New-Object System.Windows.Controls.Button
                $btn.Style = $Script:Window.FindResource('Ghost')
                $btn.Content = $fd.ActionLabel
                $btn.Padding = New-AstraThickness 14 7 14 7
                $btn.Margin = New-AstraThickness 16 0 0 0
                $btn.VerticalAlignment = 'Center'
                $btn.Tag = @{ Finding = $fd; Detail = $detail }
                $btn.Add_Click({ param($s, $e) Invoke-AstraFindingAction $s.Tag.Finding $s.Tag.Detail $s })
                [System.Windows.Controls.Grid]::SetColumn($btn, 2)
                [void]$g.Children.Add($btn)
                $Script:DiagButtons += $btn
            }
            $row.Child = $g
            [void]$list.Children.Add($row)
        }
        [void]$panel.Children.Add($list)
    }

    if ($okList.Count -gt 0) {
        $list = New-Object System.Windows.Controls.StackPanel
        $list.Visibility = 'Collapsed'
        [void]$panel.Children.Add((New-AstraGroupHeader -Label 'Em ordem' -Sub 'O que o Astra verificou e já está certo.' -Count $okList.Count -Body $list -Open $false))
        $card = New-AstraRow
        $sp = New-Object System.Windows.Controls.StackPanel
        foreach ($o in $okList) {
            $line = New-Object System.Windows.Controls.DockPanel
            $line.Margin = New-AstraThickness 0 3 0 3
            $ic = New-AstraText -Text ([string][char]0xE73E) -Size 11 -Color '#4ADE80'
            $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
            $ic.Width = 24
            $ic.VerticalAlignment = 'Top'
            $ic.Margin = New-AstraThickness 0 3 0 0
            [void]$line.Children.Add($ic)
            [void]$line.Children.Add((New-AstraText -Text $o -Size 13 -Color '#A1A1AA' -Wrap))
            [void]$sp.Children.Add($line)
        }
        $card.Child = $sp
        [void]$list.Children.Add($card)
        [void]$panel.Children.Add($list)
    }
    Update-AstraDiagSelection
    if ($Script:CurrentPage -eq 'Diag') { Start-AstraStagger $panel }
}

function New-AstraGroupHeader {
    param([string]$Label, [string]$Sub, [int]$Count, $Body, [bool]$Open, [bool]$Alert = $false, $Toggles = $null)
    $h = New-Object System.Windows.Controls.Border
    $h.Background = [System.Windows.Media.Brushes]::Transparent
    $h.Cursor = [System.Windows.Input.Cursors]::Hand
    $h.Padding = New-AstraThickness 4 14 4 8
    $dp = New-Object System.Windows.Controls.DockPanel
    $chev = New-AstraText -Text ([string][char]$(if ($Open) { 0xE70D } else { 0xE76C })) -Size 11 -Color '#8A8A93'
    $chev.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $chev.Width = 22
    $chev.VerticalAlignment = 'Center'
    [void]$dp.Children.Add($chev)
    if ($null -ne $Toggles) {
        $all = New-Object System.Windows.Controls.Button
        $all.Style = $Script:Window.FindResource('Chip')
        $all.Content = 'Marcar todos'
        $all.Margin = New-AstraThickness 0 0 0 0
        $all.VerticalAlignment = 'Center'
        $all.Tag = $Toggles
        $all.Add_Click({
            param($s, $e)
            $list = @($s.Tag)
            $turnOn = @($list | Where-Object { -not $_.IsChecked }).Count -gt 0
            foreach ($t in $list) { $t.IsChecked = $turnOn }
            $s.Content = if ($turnOn) { 'Desmarcar todos' } else { 'Marcar todos' }
            Update-AstraDiagSelection
            $e.Handled = $true
        })
        [System.Windows.Controls.DockPanel]::SetDock($all, 'Right')
        [void]$dp.Children.Add($all)
        $Script:DiagButtons += $all
    }
    $sp = New-Object System.Windows.Controls.StackPanel
    $l1 = New-Object System.Windows.Controls.StackPanel
    $l1.Orientation = 'Horizontal'
    if ($Alert) {
        $badge = New-AstraAlertBadge 20
        $badge.Margin = New-AstraThickness 0 0 8 0
        $badge.VerticalAlignment = 'Center'
        [void]$l1.Children.Add($badge)
    }
    [void]$l1.Children.Add((New-AstraText -Text $Label -Size 15 -Bold -Color $(if ($Alert) { '#F4F4F5' } else { '#ECECEE' })))
    $cb = New-Object System.Windows.Controls.Border
    $cb.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $cb.Background = New-AstraBrush $(if ($Alert) { '#3B1215' } else { '#172033' })
    $cb.Padding = New-AstraThickness 7 1 7 2
    $cb.Margin = New-AstraThickness 8 0 0 0
    $cb.VerticalAlignment = 'Center'
    $cb.Child = New-AstraText -Text "$Count" -Size 11 -Bold -Color $(if ($Alert) { '#FCA5A5' } else { '#93A4C8' })
    [void]$l1.Children.Add($cb)
    [void]$sp.Children.Add($l1)
    [void]$sp.Children.Add((New-AstraText -Text $Sub -Size 12 -Color '#71717A'))
    [void]$dp.Children.Add($sp)
    $h.Child = $dp
    $h.Tag = @{ Body = $Body; Chevron = $chev }
    $h.Add_MouseLeftButtonUp({
        param($s, $e)
        $b = $s.Tag.Body
        $open = $b.Visibility -ne 'Visible'
        $b.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
        $s.Tag.Chevron.Text = [string][char]$(if ($open) { 0xE70D } else { 0xE76C })
        if ($open) { Start-AstraStagger $b -Max 10 -StepMs 28 -StartMs 0 }
    })
    return $h
}

function Update-AstraDiagSelection {
    if (-not $Script:DiagChecks) { $Script:DiagChecks = @{} }
    $n = @($Script:DiagChecks.Values | Where-Object { $_.IsChecked }).Count
    $total = $Script:DiagChecks.Count
    $Script:UI['BtnDiagApply'].Content = if ($n -gt 0) { "Corrigir selecionados ($n)" } else { 'Corrigir selecionados' }
    $Script:UI['BtnDiagApply'].IsEnabled = ($n -gt 0) -and -not $Script:Job
    $Script:UI['DiagSelCount'].Text = if ($total -gt 0) { "$n de $total marcados" } else { '' }
}

# ---------------- Análise de desligamentos ----------------
$Script:JobEvents = @'
Get-AstraShutdownAnalysis -Days 30
'@

function Start-AstraEventAnalysis {
    param($Detail, $Button)
    $Detail.Children.Clear()
    $Detail.Visibility = 'Visible'
    [void]$Detail.Children.Add((New-AstraText -Text 'Lendo os registros do Windows...' -Size 12 -Color '#93A4C8'))
    $Script:EventDetail = $Detail
    $Script:EventButton = $Button
    Start-AstraJob -Code $Script:JobEvents -OnComplete {
        param($r)
        if ($r) { Show-AstraEventAnalysis $Script:EventDetail $r }
        if ($Script:EventButton) { $Script:EventButton.Content = 'Analisar de novo' }
    }
}

function Show-AstraEventAnalysis {
    param($Detail, $R)
    $Detail.Children.Clear()
    $box = New-Object System.Windows.Controls.Border
    $box.Background = New-AstraBrush '#0B1222'
    $box.BorderBrush = New-AstraBrush '#1E3363'
    $box.BorderThickness = New-AstraThickness 1 1 1 1
    $box.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $box.Padding = New-AstraThickness 14 12 14 12
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-AstraText -Text 'O QUE O ASTRA ENCONTROU' -Size 10 -Bold -Color '#6B7FA8'))
    $sum = New-AstraText -Text ([string]$R['Summary']) -Size 13 -Bold -Wrap
    $sum.Margin = New-AstraThickness 0 4 0 8
    [void]$sp.Children.Add($sum)
    # Agrupa quedas com a mesma causa: uma linha por causa, com as datas juntas
    $groups = [ordered]@{}
    foreach ($it in @($R['Items'])) {
        $k = "$($it['Cause'])|$($it['Detail'])"
        if (-not $groups.Contains($k)) { $groups[$k] = @{ Cause = [string]$it['Cause']; Detail = [string]$it['Detail']; Times = @(); Before = @() } }
        $groups[$k].Times += (([string]$it['Time']) -replace '\s*\(ao religar\)', '')
        if ($it['Before']) { $groups[$k].Before += [string]$it['Before'] }
    }
    foreach ($g in $groups.Values) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-AstraBrush '#0F1830'
        $card.CornerRadius = New-Object System.Windows.CornerRadius(8)
        $card.Padding = New-AstraThickness 12 10 12 10
        $card.Margin = New-AstraThickness 0 4 0 4
        $col = New-Object System.Windows.Controls.StackPanel
        $hd = New-Object System.Windows.Controls.WrapPanel
        [void]$hd.Children.Add((New-AstraText -Text $g.Cause -Size 13 -Bold -Color '#ECECEE'))
        $cnt = New-AstraBadge -Text $(if ($g.Times.Count -eq 1) { '1 vez' } else { "$($g.Times.Count) vezes" }) -Hex '#93A4C8'
        $cnt.Margin = New-AstraThickness 8 1 0 0
        [void]$hd.Children.Add($cnt)
        [void]$col.Children.Add($hd)
        $tm = New-AstraText -Text ($g.Times -join '   ·   ') -Size 11.5 -Color '#7D8BA8' -Wrap
        $tm.Margin = New-AstraThickness 0 3 0 4
        [void]$col.Children.Add($tm)
        [void]$col.Children.Add((New-AstraText -Text $g.Detail -Size 12 -Color '#AEB8CF' -Wrap))
        $bfx = @($g.Before | Select-Object -Unique)
        if ($bfx.Count) {
            $bf = New-AstraText -Text ("Erros do Windows logo antes: " + ($bfx -join ' / ')) -Size 11 -Color '#5F6E8E' -Wrap
            $bf.Margin = New-AstraThickness 0 4 0 0
            [void]$col.Children.Add($bf)
        }
        $card.Child = $col
        [void]$sp.Children.Add($card)
    }
    if (@($R['Advice']).Count -gt 0) {
        $h = New-AstraText -Text 'O QUE FAZER' -Size 10 -Bold -Color '#6B7FA8'
        $h.Margin = New-AstraThickness 0 10 0 4
        [void]$sp.Children.Add($h)
        foreach ($a in @($R['Advice'])) {
            $t = New-AstraText -Text ("•  " + $a) -Size 12 -Color '#D4D4D8' -Wrap
            $t.Margin = New-AstraThickness 0 2 0 2
            [void]$sp.Children.Add($t)
        }
    }
    $ackRow = New-Object System.Windows.Controls.DockPanel
    $ackRow.Margin = New-AstraThickness 0 12 0 0
    $ackB = New-Object System.Windows.Controls.Button
    $ackB.Style = $Script:Window.FindResource('Ghost')
    $ackB.Content = 'Já sei, parar de avisar'
    [System.Windows.Controls.DockPanel]::SetDock($ackB, 'Right')
    $ackB.Add_Click({
        Set-AstraShutdownAck
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Combinado' -Text 'O Astra não vai mais avisar sobre essas quedas. Se o PC desligar sozinho de novo a partir de agora, ele volta a avisar.'
        if (-not $Script:Job) { Start-AstraDiag }
    })
    [void]$ackRow.Children.Add($ackB)
    $ackT = New-AstraText -Text 'Se você sabe o motivo (ex.: desligou no botão ou na tomada), marque como visto. Só quedas novas voltam a aparecer.' -Size 11.5 -Color '#7D8BA8' -Wrap
    $ackT.VerticalAlignment = 'Center'
    $ackT.Margin = New-AstraThickness 0 0 12 0
    [void]$ackRow.Children.Add($ackT)
    [void]$sp.Children.Add($ackRow)
    $box.Child = $sp
    [void]$Detail.Children.Add($box)
    Start-AstraFadeIn -El $box -Ms 320 -Dy 8
}

function New-AstraToggle {
    $t = New-Object System.Windows.Controls.CheckBox
    $t.Style = $Script:Window.FindResource('Toggle')
    $t.VerticalAlignment = 'Center'
    $t.Margin = New-AstraThickness 16 0 0 0
    return $t
}


function Update-AstraTweakLayout {
    $q = ''
    if ($Script:UI['SearchBox'].Text) { $q = $Script:UI['SearchBox'].Text.Trim().ToLowerInvariant() }
    $cat = $Script:ActiveCategory
    if ($Script:TweakSort -eq 'perf') {
        $vis = 0
        foreach ($id in $Script:TweakFlatIds) {
            $it = $Script:TweakItems[$id]
            $show = ((-not $cat) -or $it.Tweak.category -eq $cat) -and ((-not $q) -or $it.Search.Contains($q))
            $it.Row.Visibility = if ($show) { 'Visible' } else { 'Collapsed' }
            if ($show) { $vis++ }
        }
        $Script:TweakFlatCount.Text = "$vis otimizaç$(if ($vis -eq 1) { 'ão' } else { 'ões' })"
        $v = if ($vis -gt 0) { 'Visible' } else { 'Collapsed' }
        $Script:TweakFlatHeader.Visibility = $v
        $Script:TweakFlatList.Visibility = $v
        foreach ($sec in $Script:Sections) { $sec.Header.Visibility = 'Collapsed'; $sec.List.Visibility = 'Collapsed' }
        if ($Script:TweakEmpty) { $Script:TweakEmpty.Visibility = if ($vis -gt 0) { 'Collapsed' } else { 'Visible' } }
        return
    }
    $totalVis = 0
    foreach ($sec in $Script:Sections) {
        $vis = 0
        foreach ($id in $sec.Ids) {
            $it = $Script:TweakItems[$id]
            $show = ((-not $cat) -or $it.Tweak.category -eq $cat) -and ((-not $q) -or $it.Search.Contains($q))
            $it.Row.Visibility = if ($show) { 'Visible' } else { 'Collapsed' }
            if ($show) { $vis++ }
        }
        $totalVis += $vis
        $v = if ($vis -gt 0) { 'Visible' } else { 'Collapsed' }
        $sec.Header.Visibility = $v
        $sec.List.Visibility = $v
    }
    if ($Script:TweakFlatHeader) { $Script:TweakFlatHeader.Visibility = 'Collapsed'; $Script:TweakFlatList.Visibility = 'Collapsed' }
    if ($Script:TweakEmpty) { $Script:TweakEmpty.Visibility = if ($totalVis -gt 0) { 'Collapsed' } else { 'Visible' } }
}

function Update-AstraSectionCounts {
    foreach ($sec in $Script:Sections) {
        $on = @($sec.Ids | Where-Object { $Script:LastStatus -and $Script:LastStatus[$_] }).Count
        $sec.Count.Text = "$on de $($sec.Ids.Count) ligadas"
    }
}

function Update-AstraTweakSummary {
    if (-not $Script:UI['TweakSummary']) { return }
    $main = @($Script:Tweaks | Where-Object { $_.category -in $Script:Categories })
    $total = $main.Count
    $on = @($main | Where-Object { $Script:LastStatus -and $Script:LastStatus[$_.id] }).Count
    $recMissing = @($main | Where-Object { (@($_.presets) -contains 'recomendado') -and -not ($Script:LastStatus -and $Script:LastStatus[$_.id]) }).Count
    $txt = "$on de $total otimizações ligadas"
    if ($recMissing -gt 0) { $txt += "  ·  $recMissing recomendada$(if ($recMissing -ne 1) { 's' }) ainda desligada$(if ($recMissing -ne 1) { 's' })" }
    $Script:UI['TweakSummary'].Text = $txt
}

function Set-AstraPendingFromToggle {
    param($Toggle)
    $id = [string]$Toggle.Tag
    $want = [bool]$Toggle.IsChecked
    $cur = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
    if ($want -eq $cur) { [void]$Script:Pending.Remove($id) }
    elseif (-not $want -and (@($Script:AppliedIds) -notcontains $id)) {
        $Toggle.IsChecked = $true
        Show-AstraDialog -Info -Glyph 0xE946 -OkText 'Entendi' -Title 'Isso já estava assim no seu Windows' -Text 'Esta configuração já estava ativa antes de você usar o Astra, então não existe um estado anterior salvo para voltar.'
        return
    } else { $Script:Pending[$id] = $want }
    Update-AstraRowVisual $id
    Update-AstraPendingSummary
}



function Set-AstraPreset {
    param([string]$Preset)
    foreach ($it in $Script:TweakItems.Values) {
        if ((@($it.Tweak.presets) -contains $Preset) -and -not $it.Toggle.IsChecked) {
            $it.Toggle.IsChecked = $true
            Set-AstraPendingFromToggle $it.Toggle
        }
    }
}

function Update-AstraTweakStatus {
    param($StatusTable)
    $Script:LastStatus = $StatusTable
    $Script:AppliedIds = @((Get-AstraState).applied | ForEach-Object { $_.id })
    $Script:Pending = @{}
    foreach ($id in $Script:TweakItems.Keys) {
        $Script:TweakItems[$id].Toggle.IsChecked = [bool]($StatusTable.ContainsKey($id) -and $StatusTable[$id])
        Update-AstraRowVisual $id
    }
    Update-AstraPendingSummary
    Update-AstraSectionCounts
    Update-AstraTweakSummary
    Update-AstraScore
    Update-AstraExtremeCard
    if ($Script:CurrentPage -eq 'Game' -and $Script:GameData) { Show-AstraGameCheck $Script:GameData }
}


function Build-AstraCategoryChips {
    $wrap = $Script:UI['CategoryChips']
    $wrap.Children.Clear()
    $Script:ChipButtons = @()
    foreach ($c in @('') + @($Script:Categories)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = if ($c) { $c } else { 'Todas' }
        $b.Tag = $c
        $b.Margin = New-AstraThickness 0 0 6 0
        $b.Add_Click({ param($s, $e) $Script:ActiveCategory = [string]$s.Tag; Update-AstraChipStyles; Update-AstraTweakLayout })
        [void]$wrap.Children.Add($b)
        $Script:ChipButtons += $b
    }
    Update-AstraChipStyles
}

function Update-AstraChipStyles {
    foreach ($b in $Script:ChipButtons) {
        $key = if ([string]$b.Tag -eq [string]$Script:ActiveCategory) { 'ChipOn' } else { 'Chip' }
        $b.Style = $Script:Window.FindResource($key)
        $b.Margin = New-AstraThickness 0 0 6 0
    }
}




function Get-AstraWeight {
    param([string]$Impact)
    switch ($Impact) { 'Alto' { return 3 } 'Médio' { return 2 } }
    return 1
}

function Update-AstraScore {
    $st = $Script:LastStatus
    if (-not $st) { return }
    $eligible = @($Script:Tweaks | Where-Object { @($_.presets).Count -gt 0 })
    $total = 0; $got = 0; $missing = 0
    foreach ($t in $eligible) {
        $w = Get-AstraWeight $t.impact
        $total += $w
        if ($st[$t.id]) { $got += $w } elseif (@($t.presets) -contains 'recomendado') { $missing++ }
    }
    $opt = if ($total -gt 0) { [int][math]::Round(100 * $got / $total) } else { 0 }
    $Script:LastOpt = $opt
    # Nota única do PC: metade otimizações aplicadas, metade problemas encontrados pela verificação
    $score = if ($null -ne $Script:LastHealth) { [int][math]::Round(($opt + [int]$Script:LastHealth) / 2) } else { $opt }
    $prev = if ($Script:LastScore -ne $null) { [double]$Script:LastScore } else { 0 }
    $Script:LastScore = $score
    Start-AstraCountUp -Text $Script:UI['ScoreText'] -From $prev -To $score -Arc $Script:UI['ScoreArc'] -Size 150 -Stroke 12 -Ms 1100
    Start-AstraCountUp -Text $Script:UI['MiniScore'] -From $prev -To $score -Arc $Script:UI['MiniArc'] -Size 44 -Stroke 5 -Ms 1100
    # Cor da nota por faixa: verde (bom), âmbar (médio), vermelho (atenção)
    $scoreHex = if ($score -ge 80) { '#4ADE80' } elseif ($score -ge 50) { '#FACC15' } else { '#F87171' }
    $scoreBrush = New-AstraBrush $scoreHex
    foreach ($n in 'ScoreArc', 'MiniArc', 'DiagArc') { if ($Script:UI[$n]) { $Script:UI[$n].Stroke = $scoreBrush } }
    foreach ($n in 'ScoreText', 'MiniScore', 'DiagScore') { if ($Script:UI[$n]) { $Script:UI[$n].Foreground = $scoreBrush } }

    if ($score -ge 80) {
        $title = 'Seu PC está excelente'; $label = 'excelente'
        $sub = 'As principais otimizações já estão ativas. Use a Limpeza de vez em quando para manter espaço livre.'
    } elseif ($score -ge 50) {
        $title = 'Bom, mas dá para melhorar'; $label = 'bom'
        $sub = if ($missing -gt 0) { "Ainda faltam $missing otimizações recomendadas. Clique em Otimizar agora para aplicá-las com segurança." } else { 'As otimizações recomendadas já estão ativas. O que falta está em Verificar problemas e em Jogos: FPS e lag.' }
    } else {
        $title = 'Seu PC precisa de atenção'; $label = 'precisa de atenção'
        $sub = "Há $missing otimizações recomendadas desligadas. Otimizar agora aplica todas e salva o estado atual para você poder desfazer."
    }
    $Script:UI['ScoreTitle'].Text = $title
    if ($null -ne $Script:LastHealth) {
        $sub = "Nota $score = otimizações $opt/100 e problemas $([int]$Script:LastHealth)/100. " + $sub
        if ([int]$Script:LastHealth -lt 80) { $sub += ' Veja os problemas em Verificar problemas.' }
    }
    $Script:UI['ScoreSub'].Text = $sub
    $tip = if ($null -ne $Script:LastHealth) { "Otimizações aplicadas: $opt/100`nProblemas encontrados: $([int]$Script:LastHealth)/100 (cada problema tira pontos)`nNota do PC: média das duas" } else { "Otimizações aplicadas: $opt/100`nRode Verificar problemas para a nota completa." }
    foreach ($n in 'ScoreText', 'MiniScore', 'DiagScore') { if ($Script:UI[$n]) { $Script:UI[$n].ToolTip = $tip } }
    if ($Script:UI['DiagScore'] -and $Script:DiagRan) { Start-AstraCountUp -Text $Script:UI['DiagScore'] -To $score -Arc $Script:UI['DiagArc'] -Size 96 -Stroke 8 -Ms 800 }
    $Script:UI['MiniScoreLabel'].Text = $label

    $normal = @($Script:Tweaks | Where-Object { $_.category -ne 'Cuidado' })
    $active = @($normal | Where-Object { $st[$_.id] }).Count
    $Script:UI['AppliedText'].Text = "$active de $($normal.Count)"
    Set-AstraBarValue $Script:UI['AppliedBar'] (100 * $active / [math]::Max(1, $normal.Count))

    $Script:SuppressToggle = $true
    $Script:UI['TogglePower'].IsChecked = [bool]$st['power-ultimate']
    $Script:SuppressToggle = $false
}

function Update-AstraStatsView {
    param($Stats)
    if (-not $Stats) { return }
    $Script:UI['FreedText'].Text = Format-AstraSize ([double]$Stats['TotalFreed'])
    if ($Stats['LastClean']) {
        $Script:UI['FreedSub'].Text = 'Última limpeza: ' + ([datetime]$Stats['LastClean']).ToString('dd/MM/yyyy HH:mm')
    }
}

# ---------------- Limpeza ----------------
function Get-AstraCleanGlyph {
    param([string]$Id)
    switch ($Id) {
        'wu-cache' { return 0xE895 } 'do-cache' { return 0xE896 } 'thumbs' { return 0xE91B }
        'crash' { return 0xE7BA } 'browsers' { return 0xE774 } 'recycle' { return 0xE74D } 'winsxs' { return 0xE713 }
    }
    return 0xE8B7
}

function Build-AstraCleanList {
    $Script:CleanItems = [ordered]@{}
    $grid = $Script:UI['CleanGrid']
    $grid.Children.Clear()
    $grid.ColumnDefinitions.Clear()
    $grid.RowDefinitions.Clear()
    foreach ($w in 1, 1) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition
        $cd.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $grid.ColumnDefinitions.Add($cd)
    }
    $i = 0
    foreach ($c in (Get-AstraCleanupTargets)) {
        if ($i % 2 -eq 0) {
            $rd = New-Object System.Windows.Controls.RowDefinition
            $rd.Height = [System.Windows.GridLength]::Auto
            $grid.RowDefinitions.Add($rd)
        }
        $card = New-AstraCard
        $card.Cursor = [System.Windows.Input.Cursors]::Hand
        $g = New-AstraGrid @('auto', '1', 'auto', 'auto')
        [void]$g.Children.Add((New-AstraIconTile -Glyph (Get-AstraCleanGlyph $c.Id) -Color '#A1A1AA'))

        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 14 0 12 0
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $c.Name -Size 14 -Bold -Wrap))
        $d = New-AstraText -Text $c.Desc -Size 12 -Color '#8A8A93' -Wrap
        $d.Margin = New-AstraThickness 0 4 0 0
        [void]$mid.Children.Add($d)
        [void]$g.Children.Add($mid)

        $size = New-AstraText -Text '—' -Size 16 -Bold
        $size.VerticalAlignment = 'Center'
        $size.Margin = New-AstraThickness 0 0 14 0
        [System.Windows.Controls.Grid]::SetColumn($size, 2)
        [void]$g.Children.Add($size)

        $cb = New-Object System.Windows.Controls.CheckBox
        $cb.Style = $Script:Window.FindResource('CardCheck')
        $cb.VerticalAlignment = 'Center'
        $cb.IsChecked = [bool]$c.Default
        $cb.Add_Checked({ Update-AstraCleanSelection })
        $cb.Add_Unchecked({ Update-AstraCleanSelection })
        [System.Windows.Controls.Grid]::SetColumn($cb, 3)
        [void]$g.Children.Add($cb)

        $card.Child = $g
        $card.Tag = $cb
        $card.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked })
        [System.Windows.Controls.Grid]::SetRow($card, [int][math]::Floor($i / 2))
        [System.Windows.Controls.Grid]::SetColumn($card, $i % 2)
        [void]$grid.Children.Add($card)
        $Script:CleanItems[$c.Id] = @{ Card = $card; Check = $cb; Size = $size; Bytes = [int64]-1 }
        $i++
    }
    Update-AstraCleanSelection
}

function Update-AstraCleanSelection {
    $total = [int64]0; $known = $false
    foreach ($it in $Script:CleanItems.Values) {
        $sel = [bool]$it.Check.IsChecked
        Set-AstraCardSelected $it.Card $sel
        if ($sel -and $it.Bytes -ge 0) { $total += $it.Bytes; $known = $true }
    }
    if ($known) { $Script:UI['CleanTotal'].Text = "~$(Format-AstraSize $total)" }
}

# ---------------- Histórico ----------------
function Build-AstraHistory {
    $panel = $Script:UI['HistoryPanel']
    $panel.Children.Clear()
    $Script:UndoButtons = @()
    $applied = @((Get-AstraState).applied)
    if ($applied.Count -eq 0) {
        $card = New-AstraCard
        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.HorizontalAlignment = 'Center'
        $sp.Margin = New-AstraThickness 0 30 0 30
        $ic = New-AstraIconTile -Glyph 0xE81C -Color '#A1A1AA' -Size 56
        $ic.HorizontalAlignment = 'Center'
        [void]$sp.Children.Add($ic)
        $t = New-AstraText -Text 'Nada aplicado ainda' -Size 16 -Bold
        $t.HorizontalAlignment = 'Center'; $t.Margin = New-AstraThickness 0 14 0 0
        [void]$sp.Children.Add($t)
        $s = New-AstraText -Text 'Quando você aplicar otimizações, elas aparecem aqui com o estado anterior salvo.' -Size 12 -Color '#8A8A93'
        $s.HorizontalAlignment = 'Center'
        [void]$sp.Children.Add($s)
        $card.Child = $sp
        $card.Margin = New-AstraThickness 0 0 0 0
        [void]$panel.Children.Add($card)
        return
    }
    foreach ($e in ($applied | Sort-Object appliedAt -Descending)) {
        $tw = $Script:AllTweaks | Where-Object { $_.id -eq $e.id } | Select-Object -First 1
        $meta = Get-AstraCategoryMeta $(if ($tw) { $tw.category } else { '' })
        $card = New-AstraCard
        $card.Margin = New-AstraThickness 0 0 0 10
        $g = New-AstraGrid @('auto', '1', 'auto')
        $icon = New-AstraIconTile -Glyph $meta.Glyph -Color $meta.Color
        $icon.VerticalAlignment = 'Center'
        [void]$g.Children.Add($icon)
        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 14 0 12 0
        $mid.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $e.name -Size 14 -Bold))
        $when = 'Aplicado em ' + ([datetime]$e.appliedAt).ToString('dd/MM/yyyy HH:mm') + '  ·  ' + (Get-AstraSnapshotSummary $e.original)
        $w = New-AstraText -Text $when -Size 12 -Color '#8A8A93' -Wrap
        $w.Margin = New-AstraThickness 0 3 0 0
        [void]$mid.Children.Add($w)
        [void]$g.Children.Add($mid)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $Script:Window.FindResource('Ghost')
        $btn.Content = 'Desfazer'
        $btn.Margin = New-AstraThickness 0 0 0 0
        $btn.VerticalAlignment = 'Center'
        $btn.Tag = $e.id
        $btn.Add_Click({
            param($s, $a)
            Show-AstraDialog -Title 'Desfazer esta otimização?' -Text 'O valor que existia antes no seu PC será restaurado.' -OkText 'Desfazer' -Glyph 0xE7A7 -Action @{ Kind = 'undo'; Ids = @([string]$s.Tag) }
        })
        [System.Windows.Controls.Grid]::SetColumn($btn, 2)
        [void]$g.Children.Add($btn)
        $card.Child = $g
        [void]$panel.Children.Add($card)
        $Script:UndoButtons += $btn
    }
}

function Get-AstraSnapshotSummary {
    param($Original)
    $parts = @()
    $r = @($Original.registry | Where-Object { $_ }).Count
    $s = @($Original.services | Where-Object { $_ }).Count
    $t = @($Original.tasks | Where-Object { $_ }).Count
    if ($r) { $parts += "$r valor(es) de registro" }
    if ($s) { $parts += "$s serviço(s)" }
    if ($t) { $parts += "$t tarefa(s)" }
    if ($Original.powerplan) { $parts += 'plano de energia' }
    if ($null -ne $Original.hibernate) { $parts += 'hibernação' }
    return 'estado salvo: ' + ($parts -join ', ')
}

# ---------------- Uso ao vivo ----------------
function Initialize-AstraNative {
    if ('AstraNative' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraNative {
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    [DllImport("kernel32.dll")] public static extern ulong GetTickCount64();
    [StructLayout(LayoutKind.Sequential)]
    public class MEMORYSTATUSEX {
        public uint dwLength = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
        public uint dwMemoryLoad; public ulong ullTotalPhys; public ulong ullAvailPhys;
        public ulong ullTotalPageFile; public ulong ullAvailPageFile; public ulong ullTotalVirtual;
        public ulong ullAvailVirtual; public ulong ullAvailExtendedVirtual;
    }
    [DllImport("kernel32.dll")] [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool GlobalMemoryStatusEx([In, Out] MEMORYSTATUSEX m);
    static long pIdle, pTotal;
    public static double CpuPercent() {
        long i, k, u;
        if (!GetSystemTimes(out i, out k, out u)) return 0;
        long total = k + u; long dI = i - pIdle; long dT = total - pTotal;
        pIdle = i; pTotal = total;
        if (dT <= 0) return 0;
        return Math.Max(0, Math.Min(100, 100.0 * (dT - dI) / dT));
    }
    public static double[] Memory() {
        var m = new MEMORYSTATUSEX();
        GlobalMemoryStatusEx(m);
        return new double[] { m.ullTotalPhys, m.ullTotalPhys - m.ullAvailPhys };
    }
}
'@
}

function Update-AstraLiveStats {
    if (-not $Script:HasNative) { return }
    try {
        $cpu = [AstraNative]::CpuPercent()
        $mem = [AstraNative]::Memory()
        $ramPct = if ($mem[0] -gt 0) { 100 * $mem[1] / $mem[0] } else { 0 }
        $Script:CpuHist.Add([double]$cpu)
        $Script:RamHist.Add([double]$ramPct)
        while ($Script:CpuHist.Count -gt 40) { $Script:CpuHist.RemoveAt(0) }
        while ($Script:RamHist.Count -gt 40) { $Script:RamHist.RemoveAt(0) }
        $Script:UI['CpuText'].Text = '{0:N0}%' -f $cpu
        $Script:UI['RamText'].Text = '{0:N0}%' -f $ramPct
        $Script:UI['LiveCpu'].Text = 'CPU {0:N0}%' -f $cpu
        $Script:UI['LiveRam'].Text = 'RAM {0:N0}%' -f $ramPct
        $hot = if ($cpu -ge 85 -or $ramPct -ge 90) { '#FACC15' } else { '#4ADE80' }
        if ($Script:LiveHot -ne $hot) { $Script:LiveHot = $hot; $Script:UI['LiveDot'].Fill = New-AstraBrush $hot }
        $Script:UI['RamSub'].Text = '{0} de {1} em uso' -f (Format-AstraSize $mem[1]), (Format-AstraSize $mem[0])
        Set-AstraSpark $Script:UI['CpuSpark'] $Script:UI['CpuLine'] $Script:CpuHist
        Set-AstraSpark $Script:UI['RamSpark'] $Script:UI['RamLine'] $Script:RamHist

        $Script:LiveTick++
        if ($Script:LiveTick % 5 -eq 1) {
            $d = New-Object System.IO.DriveInfo($env:SystemDrive)
            $used = $d.TotalSize - $d.TotalFreeSpace
            $Script:UI['DiskLabel'].Text = "DISCO $($env:SystemDrive)"
            $Script:UI['DiskText'].Text = '{0:N0}%' -f (100 * $used / $d.TotalSize)
            $Script:UI['DiskSub'].Text = '{0} livres de {1}' -f (Format-AstraSize $d.TotalFreeSpace), (Format-AstraSize $d.TotalSize)
            Set-AstraBarValue $Script:UI['DiskBar'] (100 * $used / $d.TotalSize) 900
            $up = [TimeSpan]::FromMilliseconds([double][AstraNative]::GetTickCount64())
            $Script:UI['InfoUptime'].Text = if ($up.Days -gt 0) { '{0}d {1}h {2}min' -f $up.Days, $up.Hours, $up.Minutes } else { '{0}h {1}min' -f $up.Hours, $up.Minutes }
            $Script:UI['InfoProcs'].Text = [string]([System.Diagnostics.Process]::GetProcesses().Length)
        }
    } catch { }
}

# ---------------- Jobs em segundo plano ----------------
function Set-AstraBusy {
    param([bool]$Busy)
    $Script:UI['BusyBar'].Visibility = if ($Busy) { 'Visible' } else { 'Collapsed' }
    $Script:UI['BusyBar'].IsIndeterminate = $Busy
    $Script:UI['StatusDot'].Fill = New-AstraBrush $(if ($Busy) { '#FACC15' } else { '#4ADE80' })
    Set-AstraPulse $Script:UI['StatusDot'] $Busy
    foreach ($n in 'BtnDiagRun', 'BtnDiagApply', 'BtnApply', 'BtnDiscard', 'BtnScan', 'BtnClean', 'BtnUndoAll', 'BtnQuickOptimize', 'BtnQuickClean', 'TogglePower', 'BtnStartupRefresh', 'BtnPresetRec', 'BtnPresetGamer', 'BtnRiskApply', 'BtnRiskDiscard') {
        if ($Script:UI[$n]) { $Script:UI[$n].IsEnabled = -not $Busy }
    }
    foreach ($b in @($Script:UndoButtons) + @($Script:DiagButtons) + @($Script:ToolButtons) + @($Script:StartupToggles)) { if ($b) { $b.IsEnabled = -not $Busy } }
    if ($Script:TweakItems) { foreach ($it in $Script:TweakItems.Values) { $it.Toggle.IsEnabled = -not $Busy } }
    foreach ($b in @($Script:ProgButtons) + @($Script:ProgToggles)) { if ($b) { $b.IsEnabled = -not $Busy } }
    if ($Script:UI['BtnProgAction']) { $Script:UI['BtnProgAction'].IsEnabled = -not $Busy }
    if (-not $Busy -and $null -ne $Script:ProgToggles) { Update-AstraProgSelection }
    if (-not $Busy) {
        if ($Script:TweakItems) { Update-AstraPendingSummary }
        if ($Script:DiagChecks) { Update-AstraDiagSelection }
    }
}

function Start-AstraJob {
    param([Parameter(Mandatory)][string]$Code, [object[]]$Arguments = @(), [scriptblock]$OnComplete)
    if ($Script:Job) {
        Show-AstraDialog -Info -Glyph 0xE916 -OkText 'OK' -Title 'Aguarde um instante' -Text 'Ainda estou terminando a tarefa anterior.'
        return
    }
    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    foreach ($fn in (Get-ChildItem function: | Where-Object { $_.Name -match 'Astra' })) {
        $iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry -ArgumentList $fn.Name, $fn.Definition))
    }
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraSync', $Script:Sync, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraTweaks', $Script:AllTweaks, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraVersion', $AstraVersion, ''))
    $rs = [runspacefactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Code)
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    Set-AstraBusy $true
    $Script:Job = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke(); OnComplete = $OnComplete }
}

# Texto da barra de status: mensagens técnicas viram uma frase simples (o detalhe fica em Atividade)
function Get-AstraFriendlyStatus {
    param([string]$Line)
    $msg = $Line -replace '^\[[^\]]+\]\s+\S+\s+', ''
    if ($Line -match '^\[[^\]]+\]\s+ERRO') {
        if ($msg -match '^Falha na tarefa|Erro na interface|Argument|Exception|ScriptBlock|linha:') { return 'Algo não saiu como esperado. Clique em Atividade para ver os detalhes.' }
        if ($msg.Length -gt 110) { return $msg.Substring(0, 107) + '... (veja em Atividade)' }
    }
    if ($msg.Length -gt 140) { return $msg.Substring(0, 137) + '...' }
    return $msg
}

function Invoke-AstraUiTick {
    $sb = New-Object System.Text.StringBuilder
    $line = $null
    $last = $null
    while ($Script:Sync.LogQueue.TryDequeue([ref]$line)) { [void]$sb.AppendLine($line); $last = $line; Update-AstraSplashFromLog $line }
    if ($sb.Length -gt 0) {
        $Script:UI['LogBox'].AppendText($sb.ToString())
        $Script:UI['LogBox'].ScrollToEnd()
        $Script:UI['LastLog'].Text = Get-AstraFriendlyStatus $last
    }
    $job = $Script:Job
    if ($job -and $job.Handle.IsCompleted) {
        $Script:Job = $null
        $result = $null
        try { $result = $job.PS.EndInvoke($job.Handle) }
        catch {
            $m = $_.Exception.Message
            if ($_.Exception.InnerException) { $m = $_.Exception.InnerException.Message }
            Write-AstraLog "Falha na tarefa: $m" 'ERRO'
        }
        foreach ($err in $job.PS.Streams.Error) {
            $where = ''
            try {
                $ii = $err.InvocationInfo
                if ($ii -and $ii.Line) { $where = " | linha: $($ii.Line.Trim())" }
                if ($err.ScriptStackTrace) { $where += " | em: " + (($err.ScriptStackTrace -split "`n" | Select-Object -First 2) -join ' <- ') }
            } catch { }
            Write-AstraLog "$err$where" 'ERRO'
        }
        $job.PS.Dispose()
        $job.RS.Dispose()
        Set-AstraBusy $false
        if ($job.OnComplete) {
            $value = $null
            if ($result -and $result.Count -gt 0) { $value = $result[$result.Count - 1]; if ($value -is [psobject]) { $value = $value.PSObject.BaseObject } }
            try { & $job.OnComplete $value } catch { Write-AstraLog "Erro na interface: $($_.Exception.Message)" 'ERRO' }
        }
    }
}

# Scripts executados nos runspaces (as funções Astra são copiadas para lá)
$Script:JobStatus = @'
$h = @{}
foreach ($t in $AstraTweaks) {
    try { $h[$t.id] = [bool](Test-AstraTweak -Tweak $t) } catch { $h[$t.id] = $false }
}
@{ Status = $h; Sys = (Get-AstraSystemInfo); Stats = (Get-AstraStats) }
'@

$Script:JobApply = @'
param($Ids, $RestorePoint)
if ($RestorePoint) { Write-AstraLog 'Criando ponto de restauração (pode levar 1 minuto)...'; [void](New-AstraRestorePoint) }
$ok = 0; $fail = 0
foreach ($id in $Ids) {
    $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if (-not $t) { continue }
    Write-AstraLog "Aplicando: $($t.name)..."
    try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Concluído: $ok aplicada(s) sem erros, $fail com problemas." 'OK'
'@

$Script:JobChanges = @'
param($ApplyIds, $UndoIds, $RestorePoint)
if ($RestorePoint -and @($ApplyIds).Count -gt 0) { Write-AstraLog 'Criando ponto de restauração (pode levar 1 minuto)...'; [void](New-AstraRestorePoint) }
$ok = 0; $fail = 0
foreach ($id in @($ApplyIds)) {
    if (-not $id) { continue }
    $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if (-not $t) { continue }
    Write-AstraLog "Ligando: $($t.name)..."
    try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
}
foreach ($id in @($UndoIds)) {
    if (-not $id) { continue }
    Write-AstraLog "Desligando (restaurando estado anterior): $id..."
    try { if (Undo-AstraTweak -Id $id) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$id : $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Concluído: $ok alteração(ões) sem erros, $fail com problemas." 'OK'
'@

$Script:JobUndo = @'
param($Ids)
$ok = 0; $fail = 0
foreach ($id in $Ids) {
    try { if (Undo-AstraTweak -Id $id) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$id : $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Desfazer concluído: $ok restaurada(s), $fail com problemas." 'OK'
'@

$Script:JobScan = @'
$h = @{}
foreach ($c in (Get-AstraCleanupTargets)) {
    if ($c.Id -eq 'winsxs') { $h[$c.Id] = -1; continue }
    Write-AstraLog "Analisando: $($c.Name)..."
    $h[$c.Id] = [int64](Measure-AstraCleanupTarget -Target $c)
}
Write-AstraLog 'Análise concluída.' 'OK'
@{ Sizes = $h }
'@

$Script:JobClean = @'
param($Ids)
$total = [int64]0
foreach ($c in (Get-AstraCleanupTargets | Where-Object { $Ids -contains $_.Id })) {
    Write-AstraLog "Limpando: $($c.Name)..."
    try { $total += [int64](Invoke-AstraCleanupTarget -Target $c) }
    catch { Write-AstraLog "$($c.Name): $($_.Exception.Message)" 'ERRO' }
}
Add-AstraFreed -Bytes $total
Write-AstraLog "Limpeza concluída. Total liberado: $(Format-AstraSize $total)" 'OK'
@{ Freed = $total; Stats = (Get-AstraStats) }
'@

function Start-AstraStatusRefresh {
    Start-AstraJob -Code $Script:JobStatus -OnComplete {
        param($r)
        if (-not $r) { return }
        Update-AstraTweakStatus $r['Status']
        $sys = $r['Sys']
        $Script:UI['InfoOs'].Text = $sys['Os']
        $Script:UI['InfoCpu'].Text = $sys['Cpu']
        $Script:UI['InfoGpu'].Text = $sys['Gpu']
        $Script:UI['InfoRam'].Text = "$($sys['RamGb']) GB"
        $Script:UI['CpuSub'].Text = $sys['Cpu']
        $Script:UI['PlanText'].Text = $sys['Plan']
        Update-AstraStatsView $r['Stats']
        if ($Script:DiagRan -and $Script:DiagStale) { $Script:DiagStale = $false; Start-AstraDiag }
    }
}

function Start-AstraScan {
    foreach ($it in $Script:CleanItems.Values) { $it.Size.Text = '...' }
    $Script:UI['CleanTotal'].Text = 'Analisando...'
    Start-AstraJob -Code $Script:JobScan -OnComplete {
        param($r)
        if (-not $r) { return }
        $sizes = $r['Sizes']
        $all = [int64]0
        foreach ($id in $sizes.Keys) {
            $v = [int64]$sizes[$id]
            $it = $Script:CleanItems[$id]
            $it.Bytes = $v
            if ($v -lt 0) { $it.Size.Text = 'n/d' } else { $it.Size.Text = Format-AstraSize $v; $all += $v }
        }
        $Script:UI['CleanSub'].Text = "Total encontrado: $(Format-AstraSize $all). O valor grande acima soma só os itens selecionados."
        Update-AstraCleanSelection
    }
}


# ---------------- Diagnóstico ----------------
$Script:JobDiag = @'
Invoke-AstraDiagnostics -Tweaks $AstraTweaks
'@

function Start-AstraDiag {
    $Script:UI['DiagTitle'].Text = 'Analisando o seu PC...'
    $Script:UI['DiagSub'].Text = 'Lendo hardware, configurações, inicialização e registros de eventos. Leva alguns segundos.'
    $Script:UI['DiagScore'].Text = '..'
    Start-AstraJob -Code $Script:JobDiag -OnComplete {
        param($r)
        if ($r) { Show-AstraDiagResult $r }
    }
}

function Get-AstraSeverityMeta {
    param([string]$Severity)
    switch ($Severity) {
        'alta'  { return @{ Label = 'Importante'; Color = '#F87171' } }
        'media' { return @{ Label = 'Recomendado'; Color = '#E4E4E7' } }
        'baixa' { return @{ Label = 'Opcional'; Color = '#71717A' } }
    }
    return @{ Label = 'Para saber'; Color = '#A1A1AA' }
}





function Invoke-AstraFindingAction {
    param($Finding, $Detail = $null, $Button = $null)
    switch ($Finding.Action) {
        'tweak' {
            $t = $Script:AllTweaks | Where-Object { $_.id -eq $Finding.Target } | Select-Object -First 1
            $rp = [bool]$Script:RestorePref
            Show-AstraDialog -Title "$(if ($t.fix) { 'Corrigir' } else { 'Aplicar' }): $($t.name)?" -OkText $(if ($t.fix) { 'Corrigir' } else { 'Aplicar' }) -Text 'O estado atual será salvo para você poder desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = @($Finding.Target); RestorePoint = $rp }
        }
        'undo' {
            Show-AstraDialog -Title 'Desfazer esta otimização?' -Text 'O valor que existia antes no seu PC será restaurado.' -OkText 'Desfazer' -Glyph 0xE7A7 -Action @{ Kind = 'undo'; Ids = @($Finding.Target) }
        }
        'clean' { Show-AstraPage 'Clean'; Start-AstraScan }
        'page' { Show-AstraPage $Finding.Target }
        'analyze' { if ($Detail) { Start-AstraEventAnalysis $Detail $Button } }
        'run' {
            try { Start-Process $Finding.Target } catch { Write-AstraLog "Não foi possível abrir $($Finding.Target): $($_.Exception.Message)" 'ERRO' }
        }
    }
}


# ---------------- Ferramentas ----------------
$Script:JobTool = @'
param($Id)
Invoke-AstraTool -Id $Id
'@

function Get-AstraToolDefs {
    return @(
        @{ Id = 'repair'; Glyph = 0xE90F; Title = 'Reparar arquivos do Windows'; Desc = 'Roda o DISM e o SFC para encontrar e consertar arquivos corrompidos do sistema. Resolve erros estranhos, travamentos e programas que não abrem.'; Time = '15 a 30 minutos'; Confirm = $true }
        @{ Id = 'winupdate'; Glyph = 0xE895; Title = 'Reativar o Windows Update'; Desc = 'Liga de uma vez tudo o que o Windows Update precisa: os serviços, as políticas de bloqueio, as pausas e as tarefas agendadas. Não deixa pela metade. Use quando o Update foi desligado por outro otimizador ou por um "Windows Update Blocker".'; Time = 'menos de 1 minuto'; Confirm = $true }
        @{ Id = 'network'; Glyph = 0xE968; Title = 'Resetar a rede'; Desc = 'Reseta o Winsock, o TCP/IP e o cache de DNS. Use quando a internet estiver estranha, sites não abrirem ou o ping estiver instável. Pede reinício.'; Time = 'menos de 1 minuto'; Confirm = $true }
        @{ Id = 'dns'; Glyph = 0xE774; Title = 'Limpar cache de DNS'; Desc = 'Resolve sites que não carregam ou abrem uma versão antiga depois de mudanças no provedor.'; Time = 'instantâneo'; Confirm = $false }
        @{ Id = 'explorer'; Glyph = 0xE72C; Title = 'Reiniciar o Explorer'; Desc = 'Recarrega a barra de tarefas, o Menu Iniciar e a área de trabalho. Útil quando algo some ou trava, e para aplicar o menu de contexto clássico.'; Time = 'alguns segundos'; Confirm = $false }
        @{ Id = 'restorepoint'; Glyph = 0xE777; Title = 'Criar ponto de restauração'; Desc = 'Salva uma cópia das configurações do Windows para você voltar no tempo se algo der errado.'; Time = 'cerca de 1 minuto'; Confirm = $false }
    )
}

function Build-AstraTools {
    $panel = $Script:UI['ToolsPanel']
    $panel.Children.Clear()
    $Script:ToolButtons = @()
    [void]$panel.Children.Add((Build-AstraBenchCard))
    foreach ($t in (Get-AstraToolDefs)) {
        $row = New-AstraRow
        $row.Padding = New-AstraThickness 18 16 18 16
        $row.Margin = New-AstraThickness 0 0 0 8
        $g = New-AstraGrid @('auto', '1', 'auto')
        $icon = New-AstraIconTile -Glyph $t.Glyph -Color '#D4D4D8'
        $icon.VerticalAlignment = 'Center'
        [void]$g.Children.Add($icon)
        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 16 0 16 0
        $mid.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $t.Title -Size 14 -Bold))
        $d = New-AstraText -Text $t.Desc -Size 12 -Color '#8A8A93' -Wrap
        $d.Margin = New-AstraThickness 0 3 0 0
        [void]$mid.Children.Add($d)
        $tm = New-AstraText -Text "Tempo: $($t.Time)" -Size 11 -Color '#55555C'
        $tm.Margin = New-AstraThickness 0 4 0 0
        [void]$mid.Children.Add($tm)
        [void]$g.Children.Add($mid)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $Script:Window.FindResource('Ghost')
        $btn.Content = 'Executar'
        $btn.Margin = New-AstraThickness 0 0 0 0
        $btn.VerticalAlignment = 'Center'
        $btn.Tag = $t
        $btn.Add_Click({
            param($s, $e)
            $t = $s.Tag
            if ($t.Confirm) {
                Show-AstraDialog -Title "$($t.Title)?" -OkText 'Executar' -Glyph $t.Glyph -Text "$($t.Desc) Tempo estimado: $($t.Time). Você pode continuar usando o PC enquanto isso." -Action @{ Kind = 'tool'; Id = $t.Id }
            } else { Invoke-AstraDialogAction @{ Kind = 'tool'; Id = $t.Id } }
        })
        [System.Windows.Controls.Grid]::SetColumn($btn, 2)
        [void]$g.Children.Add($btn)
        $row.Child = $g
        [void]$panel.Children.Add($row)
        $Script:ToolButtons += $btn
    }
}

# ---------------- Janela de seleção (lista com interruptores) ----------------
function Show-AstraPick {
    param([string]$Title, [string]$Sub, [object[]]$Items, [string]$OkText = 'OK', [scriptblock]$OnOk, [switch]$Danger)
    $Script:UI['PickTitle'].Text = $Title
    $Script:UI['PickSub'].Text = $Sub
    $Script:UI['PickOk'].Content = $OkText
    $Script:UI['PickOk'].Style = $Script:Window.FindResource($(if ($Danger) { 'Danger' } else { 'Primary' }))
    $panel = $Script:UI['PickPanel']
    $panel.Children.Clear()
    $Script:PickToggles = @()
    $lastGroup = $null
    foreach ($it in $Items) {
        if ($it.Group -and $it.Group -ne $lastGroup) {
            $lastGroup = $it.Group
            $h = New-AstraText -Text ([string]$it.Group).ToUpper() -Size 10 -Bold -Color '#6B7FA8'
            $h.Margin = New-AstraThickness 2 10 0 6
            [void]$panel.Children.Add($h)
        }
        $row = New-AstraRow -Tone $(if ($it.Danger) { 'risk' } else { 'normal' })
        $row.Padding = New-AstraThickness 14 9 14 9
        $row.Margin = New-AstraThickness 0 0 0 4
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $g = New-AstraGrid @('1', 'auto')
        $mid = New-Object System.Windows.Controls.StackPanel
        $t1 = New-AstraText -Text ([string]$it.Title) -Size 13 -Bold
        $t1.TextTrimming = 'CharacterEllipsis'
        $t1.ToolTip = [string]$it.Title
        [void]$mid.Children.Add($t1)
        if ($it.Sub) { [void]$mid.Children.Add((New-AstraText -Text ([string]$it.Sub) -Size 11 -Color $(if ($it.Danger) { '#F87171' } else { '#8A8A93' }) -Wrap)) }
        [void]$g.Children.Add($mid)
        $tg = New-AstraToggle
        $tg.IsChecked = [bool]$it.Checked
        $tg.Tag = $it.Key
        [System.Windows.Controls.Grid]::SetColumn($tg, 1)
        [void]$g.Children.Add($tg)
        $row.Child = $g
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked })
        [void]$panel.Children.Add($row)
        $Script:PickToggles += $tg
    }
    $Script:PickOnOk = $OnOk
    $Script:UI['PickOverlay'].Visibility = 'Visible'
    Start-AstraFadeIn -El $Script:UI['PickOverlay'] -Ms 180 -Dy 0
    Start-AstraFadeIn -El $Script:UI['PickCard'] -Ms 260 -Dy 14
}

function Close-AstraPick { $Script:UI['PickOverlay'].Visibility = 'Collapsed' }

# ---------------- Exportar / importar configuração ----------------
function Export-AstraConfig {
    $items = @()
    foreach ($t in @($Script:Tweaks | Sort-Object { if ($_.category -eq 'Cuidado') { 1 } else { 0 } }, category)) {
        $items += @{ Key = $t.id; Title = $t.name; Group = $t.category; Checked = [bool]($Script:LastStatus -and $Script:LastStatus[$t.id]); Danger = ($t.category -eq 'Cuidado') }
    }
    Show-AstraPick -Title 'Exportar configuração' -Sub 'Escolha o que vai no arquivo. Já vem marcado o que está ligado neste PC. Depois é só importar no outro PC por Desfazer mudanças > Importar config.' -Items $items -OkText 'Salvar arquivo' -OnOk {
        param($Sel)
        if (@($Sel).Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Marque pelo menos uma otimização.'; return }
        $dlg = New-Object Microsoft.Win32.SaveFileDialog
        $dlg.Filter = 'Configuração do Astra (*.astra)|*.astra|JSON (*.json)|*.json'
        $dlg.FileName = 'astra-config-' + (Get-Date).ToString('yyyy-MM-dd') + '.astra'
        if (-not $dlg.ShowDialog($Script:Window)) { return }
        $cfg = [ordered]@{ format = 'astra-config'; version = 1; app = $AstraVersion; created = (Get-Date).ToString('s'); tweaks = @($Sel) }
        try {
            ($cfg | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
            Write-AstraLog "Configuração exportada ($(@($Sel).Count) itens): $($dlg.FileName)" 'OK'
            Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Configuração salva' -Text "$(@($Sel).Count) otimização(ões) salvas em $($dlg.FileName). Copie o arquivo para o outro PC e use Desfazer mudanças > Importar config."
        } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível salvar' -Text $_.Exception.Message }
    }
}

function Import-AstraConfig {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Configuração do Astra (*.astra;*.json)|*.astra;*.json|Todos os arquivos|*.*'
    if (-not $dlg.ShowDialog($Script:Window)) { return }
    try {
        $cfg = Get-Content -LiteralPath $dlg.FileName -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($cfg.format -ne 'astra-config') { throw 'Este arquivo não é uma configuração do Astra.' }
    } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text $_.Exception.Message; return }
    $ids = @($cfg.tweaks | ForEach-Object { [string]$_ })
    $items = @()
    $unknown = 0
    foreach ($id in $ids) {
        $it = $Script:TweakItems[$id]
        if (-not $it) { $unknown++; continue }
        $active = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
        $items += @{ Key = $id; Title = $it.Tweak.name; Group = $it.Tweak.category; Checked = (-not $active); Danger = $it.Risk; Sub = $(if ($active) { 'Já está ligada neste PC' } else { '' }) }
    }
    if ($items.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada para importar' -Text 'O arquivo não tem otimizações conhecidas por esta versão do Astra.'; return }
    $extra = if ($unknown) { " $unknown item(ns) do arquivo não existem nesta versão e foram ignorados." } else { '' }
    Show-AstraPick -Title 'Importar configuração' -Sub ("Arquivo criado em $($cfg.created) (Astra $($cfg.app)). Os itens marcados vão para a lista de Otimizações como alterações pendentes; nada é aplicado sem você clicar em Aplicar." + $extra) -Items $items -OkText 'Carregar' -OnOk {
        param($Sel)
        $n = 0; $risk = 0
        foreach ($id in @($Sel)) {
            $it = $Script:TweakItems[$id]
            if (-not $it -or $it.Toggle.IsChecked) { continue }
            $it.Toggle.IsChecked = $true
            Set-AstraPendingFromToggle $it.Toggle
            $n++
            if ($it.Risk) { $risk++ }
        }
        Show-AstraPage 'Tweaks'
        $txt = "$n alteração(ões) carregadas como pendentes. Revise e clique em Aplicar alterações."
        if ($risk) { $txt += " $risk delas estão na aba Cuidado e também precisam ser aplicadas lá (ou pelo mesmo botão)." }
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Configuração carregada' -Text $txt
    }
}

# ---------------- Programas ----------------
$Script:JobWingetScan = @'
@{ Items = @(Get-AstraWingetUpgrades) }
'@
$Script:JobWingetSearch = @'
param($Q)
@{ Items = @(Get-AstraWingetSearch -Query $Q) }
'@
$Script:JobWingetRun = @'
param($Ids, $Upgrade)
if ($Upgrade) { Invoke-AstraWingetInstall -Ids $Ids -Upgrade } else { Invoke-AstraWingetInstall -Ids $Ids }
'@
$Script:JobBloatScan = @'
@{ Items = @(Get-AstraBloatInstalled) }
'@
$Script:JobBloatRemove = @'
param($Pkgs)
Remove-AstraBloat -Packages $Pkgs
'@
$Script:JobInstalledScan = @'
@{ Items = @(Get-AstraInstalledPrograms) }
'@
$Script:JobUninstall = @'
param($Program)
$r = Invoke-AstraUninstall -Program $Program
$left = @()
if ($r.Ran) { $left = @(Find-AstraLeftovers -Program $Program) }
@{ Ran = $r.Ran; Still = $r.StillInstalled; Left = $left }
'@
$Script:JobRuntimes = @'
@{ Items = @(Get-AstraRuntimeStatus) }
'@
$Script:JobDrivers = @'
@{ Items = @(Get-AstraDriverReport) }
'@
$Script:JobLeftovers = @'
param($Items)
Remove-AstraLeftovers -Items $Items
'@

function Get-AstraProgTabDefs {
    return @(
        @{ Key = 'update'; Label = 'Atualizar' }
        @{ Key = 'install'; Label = 'Instalar' }
        @{ Key = 'bloat'; Label = 'Apps do Windows' }
        @{ Key = 'installed'; Label = 'Desinstalar' }
        @{ Key = 'wu'; Label = 'Windows Update' }
    )
}

function Build-AstraProgTabs {
    $wp = $Script:UI['ProgTabs']
    $wp.Children.Clear()
    $Script:ProgTabButtons = @{}
    foreach ($t in (Get-AstraProgTabDefs)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = $t.Label
        $b.Tag = $t.Key
        $b.Style = $Script:Window.FindResource('Chip')
        $b.Add_Click({ param($s, $e) Set-AstraProgTab $s.Tag })
        [void]$wp.Children.Add($b)
        $Script:ProgTabButtons[$t.Key] = $b
    }
}

function New-AstraSmallButton {
    param([string]$Text, [string]$Style = 'Ghost', [scriptblock]$OnClick)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource($Style)
    $b.Content = $Text
    $b.Padding = New-AstraThickness 14 8 14 8
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.Add_Click($OnClick)
    $Script:ProgButtons += $b
    return $b
}

function Set-AstraProgTab {
    param([string]$Tab)
    $Script:ProgTab = $Tab
    foreach ($k in $Script:ProgTabButtons.Keys) { $Script:ProgTabButtons[$k].Style = $Script:Window.FindResource($(if ($k -eq $Tab) { 'ChipOn' } else { 'Chip' })) }
    $top = $Script:UI['ProgTopActions']
    $top.Children.Clear()
    $Script:ProgButtons = @()
    $Script:UI['ProgSearch'].Text = ''
    if (-not $Script:WingetState -or $Script:WingetState.State -ne 'ok') { $Script:WingetState = Test-AstraWinget }
    $hasWinget = $Script:WingetState.State -eq 'ok'
    switch ($Tab) {
        'update' {
            $Script:UI['ProgTitle'].Text = 'Atualizar programas'
            $Script:UI['ProgSub'].Text = 'Usa o winget, o gerenciador de pacotes oficial da Microsoft. Os programas são baixados do site de cada fabricante.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Procurar atualizações' 'Ghost' { Start-AstraProgScan 'update' }))
            $Script:UI['BtnProgAction'].Content = 'Atualizar selecionados'
        }
        'install' {
            $Script:UI['ProgTitle'].Text = 'Instalar programas'
            $Script:UI['ProgSub'].Text = 'Marque o que quiser e instale tudo de uma vez, sem abrir sites. Pesquise para achar qualquer outro programa do winget (Enter).'
            $Script:UI['ProgSearchBox'].Visibility = 'Visible'
            $Script:UI['ProgSearchHint'].Text = 'Buscar no winget e apertar Enter...'
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionados'
        }
        'bloat' {
            $Script:UI['ProgTitle'].Text = 'Apps que vêm com o Windows'
            $Script:UI['ProgSub'].Text = 'Remove para todos os usuários, apaga os dados locais do app e impede que volte em contas novas. Dá para reinstalar pela Microsoft Store.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Marcar recomendados' 'Ghost' {
                $rec = @{}
                foreach ($it in @($Script:ProgData['bloat'])) { if ($it.Rec -eq 'alta') { $rec[$it.Pkg] = $true } }
                foreach ($t in $Script:ProgToggles) { $t.IsChecked = $rec.ContainsKey([string]$t.Tag) }
                Update-AstraProgSelection
            }))
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'bloat' }))
            $Script:UI['BtnProgAction'].Content = 'Remover selecionados'
        }
        'installed' {
            $Script:UI['ProgTitle'].Text = 'Desinstalar e limpar restos'
            $Script:UI['ProgSub'].Text = 'Roda o desinstalador do programa e depois procura pastas, atalhos e chaves de registro que ficaram para trás. Você escolhe o que apagar: pastas vão para a Lixeira e o registro ganha um backup.'
            $Script:UI['ProgSearchBox'].Visibility = 'Visible'
            $Script:UI['ProgSearchHint'].Text = 'Filtrar programas...'
            [void]$top.Children.Add((New-AstraSmallButton 'Atualizar lista' 'Ghost' { Start-AstraProgScan 'installed' }))
        }
        'runtimes' {
            $Script:UI['ProgTitle'].Text = 'Componentes para jogos e programas'
            $Script:UI['ProgSub'].Text = 'Visual C++, DirectX, .NET e outros que jogos e programas pedem para abrir (erros como "VCRUNTIME140.dll não encontrado" ou "d3dx9_43.dll"). Vem marcado o que é recomendado e ainda falta. Instalado pelo winget, direto da Microsoft.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'runtimes' }))
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionados'
        }
        'wu' {
            $Script:UI['ProgTitle'].Text = 'Windows Update manual'
            $Script:UI['ProgSub'].Text = 'Escolha quais atualizações do Windows instalar, mesmo com o Windows Update desligado. O serviço liga só durante a busca e a instalação e volta a ficar como estava.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Procurar atualizações do Windows' 'Ghost' { Start-AstraProgScan 'wu' }))
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionadas'
        }
        'drivers' {
            $Script:UI['ProgTitle'].Text = 'Drivers'
            $Script:UI['ProgSub'].Text = 'Mostra dispositivos com problema e a versão e idade dos drivers principais. Cada um tem o link oficial do fabricante para baixar a versão mais nova.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'drivers' }))
            [void]$top.Children.Add((New-AstraSmallButton 'Gerenciador de Dispositivos' 'Ghost' { Start-Process devmgmt.msc }))
        }
    }
    $Script:UI['ProgBar'].Visibility = if ($Tab -in 'installed', 'drivers') { 'Collapsed' } else { 'Visible' }
    if ($Tab -in 'update', 'install', 'runtimes') {
        if (-not $hasWinget) {
            $Script:UI['ProgSub'].Text = $(if ($Script:WingetState.State -eq 'broken') { 'O winget está instalado, mas não está funcionando. O Astra pode reparar ou reinstalar direto do GitHub oficial da Microsoft, sem a Store e sem o Windows Update.' } else { 'O winget não foi encontrado. O Astra baixa e instala direto do GitHub oficial da Microsoft, sem precisar da Store nem do Windows Update.' })
            [void]$top.Children.Add((New-AstraSmallButton $(if ($Script:WingetState.State -eq 'broken') { 'Reparar winget' } else { 'Instalar winget' }) 'Primary' { Request-AstraWingetInstall }))
        } elseif ($Tab -eq 'update') {
            [void]$top.Children.Add((New-AstraSmallButton 'Reparar winget' 'Ghost' { Request-AstraWingetInstall }))
        }
    }
    Show-AstraProgList
    if (-not $Script:Job -and $Tab -in 'update', 'bloat', 'installed', 'runtimes', 'drivers' -and $null -eq $Script:ProgData[$Tab] -and ($hasWinget -or $Tab -ne 'update')) { Start-AstraProgScan $Tab }
    Set-AstraBusy ([bool]$Script:Job)
}

$Script:JobWingetInstall = @'
Install-AstraWinget
'@

function Request-AstraWingetInstall {
    Show-AstraDialog -Title 'Instalar ou reparar o winget?' -OkText 'Continuar' -Glyph 0xE896 -Text 'O Astra baixa o App Installer e as dependências direto do GitHub oficial da Microsoft (cerca de 230 MB) e instala sem usar a Store nem o Windows Update. Se o winget só estiver quebrado, ele tenta reparar primeiro, o que é bem mais rápido.' -Action @{ Kind = 'wingetinstall' }
}

function Start-AstraProgScan {
    param([string]$Tab)
    $code = switch ($Tab) { 'wu' { $Script:JobWuScan } 'update' { $Script:JobWingetScan } 'bloat' { $Script:JobBloatScan } 'installed' { $Script:JobInstalledScan } 'runtimes' { $Script:JobRuntimes } 'drivers' { $Script:JobDrivers } }
    $Script:ProgScanTab = $Tab
    $Script:ProgLoading = $Tab
    Show-AstraProgList
    Start-AstraJob -Code $code -OnComplete {
        param($r)
        $Script:ProgLoading = $null
        if ($r) { $Script:ProgData[$Script:ProgScanTab] = @($r['Items']) } else { $Script:ProgData[$Script:ProgScanTab] = @() }
        if ($r -and $Script:ProgScanTab -eq 'update' -and $Script:WingetState.State -ne 'ok') { $Script:WingetState = @{ State = 'ok'; Version = '' }; Set-AstraProgTab $Script:ProgTab; return }
        if ($Script:ProgTab -eq $Script:ProgScanTab) { Show-AstraProgList }
        Update-AstraNavBadges
    }
}

function New-AstraProgRow {
    param([string]$Title, [string]$Sub, [string]$Sub2 = '', $Key = $null, [bool]$Checked = $false, [string]$Warn = '', $Button = $null, $Badges = $null)
    $row = New-AstraRow
    $row.Padding = New-AstraThickness 16 10 16 10
    $g = New-AstraGrid @('1', 'auto')
    $mid = New-Object System.Windows.Controls.StackPanel
    $t1 = New-AstraText -Text $Title -Size 14 -Bold
    $t1.TextTrimming = 'CharacterEllipsis'
    if ($Badges) {
        $wl = New-Object System.Windows.Controls.WrapPanel
        [void]$wl.Children.Add($t1)
        foreach ($bg in $Badges) {
            $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]
            $bd.Margin = New-AstraThickness 8 1 0 0
            $bd.VerticalAlignment = 'Center'
            if ($bg.Count -gt 2) { $bd.ToolTip = $bg[2] }
            [void]$wl.Children.Add($bd)
        }
        [void]$mid.Children.Add($wl)
    } else { [void]$mid.Children.Add($t1) }
    if ($Sub) { [void]$mid.Children.Add((New-AstraText -Text $Sub -Size 12 -Color '#8A8A93' -Wrap)) }
    if ($Sub2) { $s2 = New-AstraText -Text $Sub2 -Size 11 -Color '#55555C'; $s2.TextTrimming = 'CharacterEllipsis'; [void]$mid.Children.Add($s2) }
    if ($Warn) { $w = New-AstraText -Text $Warn -Size 12 -Color '#FACC15' -Wrap; $w.Margin = New-AstraThickness 0 3 0 0; [void]$mid.Children.Add($w) }
    [void]$g.Children.Add($mid)
    if ($null -ne $Key) {
        $tg = New-AstraToggle
        $tg.IsChecked = $Checked
        $tg.Tag = $Key
        $tg.Add_Click({ Update-AstraProgSelection })
        [System.Windows.Controls.Grid]::SetColumn($tg, 1)
        [void]$g.Children.Add($tg)
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Update-AstraProgSelection })
        $Script:ProgToggles += $tg
    } elseif ($Button) {
        [System.Windows.Controls.Grid]::SetColumn($Button, 1)
        [void]$g.Children.Add($Button)
    }
    $row.Child = $g
    return $row
}

function Add-AstraProgHeader {
    param([string]$Text)
    $h = New-AstraText -Text $Text.ToUpper() -Size 10 -Bold -Color '#6B7FA8'
    $h.Margin = New-AstraThickness 4 12 0 6
    [void]$Script:UI['ProgPanel'].Children.Add($h)
}

function Add-AstraProgNote {
    param([string]$Text)
    $row = New-AstraRow
    $row.Child = New-AstraText -Text $Text -Color '#8A8A93' -Wrap
    [void]$Script:UI['ProgPanel'].Children.Add($row)
}

function Show-AstraProgList {
    $panel = $Script:UI['ProgPanel']
    $panel.Children.Clear()
    $Script:ProgToggles = @()
    $tab = $Script:ProgTab
    if ($Script:ProgLoading -eq $tab) {
        $msg = switch ($tab) { 'wu' { 'Procurando atualizações do Windows (pode levar alguns minutos)...' } 'update' { 'Procurando atualizações pelo winget (pode levar até 1 minuto)...' } 'bloat' { 'Verificando apps instalados...' } 'runtimes' { 'Verificando componentes instalados...' } 'drivers' { 'Lendo dispositivos e drivers...' } default { 'Lendo programas instalados...' } }
        Add-AstraProgNote $msg
        Update-AstraProgSelection
        return
    }
    switch ($tab) {
        'wu' { Show-AstraWuList $panel }
        'update' {
            $items = $Script:ProgData['update']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Procurar atualizações.' }
            elseif (@($items).Count -eq 0) { Add-AstraProgNote 'Tudo atualizado. Nenhum programa com versão nova no winget.' }
            else { foreach ($it in $items) { [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub "$($it.Version)  →  $($it.Available)" -Sub2 $it.Id -Key $it.Id -Checked $true)) } }
        }
        'install' {
            if (@($Script:ProgData['search']).Count -gt 0) {
                Add-AstraProgHeader 'Resultados da busca'
                foreach ($it in $Script:ProgData['search']) { [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub "versão $($it.Version)" -Sub2 $it.Id -Key $it.Id)) }
            }
            $last = ''
            foreach ($it in (Get-AstraWingetCatalog)) {
                if ($it.Group -ne $last) { $last = $it.Group; Add-AstraProgHeader $it.Group }
                [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub2 $it.Id -Key $it.Id))
            }
        }
        'bloat' {
            $items = $Script:ProgData['bloat']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Verificar.' }
            elseif (@($items).Count -eq 0) { Add-AstraProgNote 'Nenhum app da lista está instalado. Seu Windows já está limpo.' }
            else {
                Add-AstraProgNote 'Sobre desempenho: a maioria desses apps não roda sozinha, então remover libera espaço e limpa o Menu Iniciar, mas muda pouco a velocidade. O ganho real vem dos que ficam em segundo plano, marcados com impacto médio.'
                $recMeta = @{ alta = @('Remover: recomendado', '#4ADE80'); media = @('Remover: se não usa', '#E4E4E7'); baixa = @('Remover: opcional', '#A1A1AA'); nao = @('Remover: não recomendo', '#F87171') }
                $perfMeta = @{ nenhum = @('Desempenho: sem efeito', '#71717A', 'Não roda em segundo plano. Remover só libera espaço e limpa o menu.'); baixo = @('Desempenho: ganho pequeno', '#A1A1AA', 'Às vezes atualiza dados em segundo plano.'); medio = @('Desempenho: ganho perceptível', '#FACC15', 'Abre com o Windows ou fica rodando em segundo plano, usando RAM e CPU.') }
                $last = ''
                $groupNames = @{ alta = 'Recomendo remover'; media = 'Remova se não usa'; baixa = 'Opcional'; nao = 'Melhor manter' }
                foreach ($it in $items) {
                    $rk = if ($it.Rec) { [string]$it.Rec } else { 'media' }
                    $pk = if ($it.Perf) { [string]$it.Perf } else { 'nenhum' }
                    if ($rk -ne $last) { $last = $rk; Add-AstraProgHeader $groupNames[$rk] }
                    $warn = if (-not $it.Safe) { 'Atenção: ' + $it.Note } else { '' }
                    $sub = if ($it.Safe) { $it.Note } else { '' }
                    $badges = @(, @($recMeta[$rk][0], $recMeta[$rk][1])) + @(, @($perfMeta[$pk][0], $perfMeta[$pk][1], $perfMeta[$pk][2]))
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub $sub -Sub2 $it.Pkg -Key $it.Pkg -Warn $warn -Badges $badges))
                }
            }
        }
        'runtimes' {
            $items = $Script:ProgData['runtimes']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Verificar de novo.' }
            else {
                $last = ''
                foreach ($it in $items) {
                    if ($it.Group -ne $last) { $last = $it.Group; Add-AstraProgHeader $it.Group }
                    $sub = if ($it.Installed) { 'Já instalado (marque para reinstalar ou reparar)' } elseif ($it.Rec) { 'Falta instalar · recomendado' } else { 'Não instalado · opcional' }
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub $sub -Sub2 $it.Id -Key $it.Id -Checked ([bool]($it.Rec -and -not $it.Installed))))
                }
            }
        }
        'drivers' {
            $rep = @($Script:ProgData['drivers']) | Select-Object -First 1
            if ($null -eq $rep) { Add-AstraProgNote 'Clique em Verificar de novo.' }
            else {
                if ($rep['WuOff']) { Add-AstraProgNote 'O Windows Update está desativado, então o Windows não instala nem atualiza drivers sozinho. Use os links abaixo ou religue o Windows Update.' }
                if (@($rep['Problems']).Count -gt 0) {
                    Add-AstraProgHeader 'Dispositivos com problema'
                    foreach ($d in $rep['Problems']) {
                        $b = New-Object System.Windows.Controls.Button
                        $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Baixar driver'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                        $b.Tag = $d.Link
                        $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                        [void]$panel.Children.Add((New-AstraProgRow -Title $d.Name -Warn ('Problema: ' + $d.Why) -Button $b))
                    }
                } else { Add-AstraProgHeader 'Nenhum dispositivo com problema' }
                if ($rep['Board']) {
                    Add-AstraProgHeader 'Placa-mãe'
                    $b = New-Object System.Windows.Controls.Button
                    $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Drivers da placa-mãe'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                    $b.Tag = $rep['BoardLink']
                    $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                    [void]$panel.Children.Add((New-AstraProgRow -Title $rep['Board'] -Sub 'Chipset, áudio e rede da placa-mãe costumam estar no site do fabricante dela.' -Button $b))
                }
                if (@($rep['Main'] | Where-Object { $_.Kind -eq 'SYSTEM' }).Count) { Add-AstraProgNote 'Chipset: datas antigas (2015, 2016...) são normais. A AMD e a Intel reaproveitam esses arquivos mesmo no pacote mais novo, então a data não indica que está desatualizado.' }
                $last = ''
                foreach ($d in @($rep['Main'])) {
                    if ($d.Class -ne $last) { $last = $d.Class; Add-AstraProgHeader $d.Class }
                    $b = New-Object System.Windows.Controls.Button
                    $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Site do fabricante'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                    $b.Tag = $d.Link
                    $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                    # Chipset da AMD/Intel reaproveita arquivos com datas antigas mesmo no pacote mais novo
                    $warn = if ($d.Kind -ne 'SYSTEM' -and $d.Age -gt 365) { "Driver com $([int]($d.Age / 30)) meses: vale procurar uma versão nova." } else { '' }
                    $sub = "$($d.Provider)  ·  versão $($d.Version)$(if ($d.Date) { "  ·  $($d.Date)" })"
                    [void]$panel.Children.Add((New-AstraProgRow -Title $d.Name -Sub $sub -Warn $warn -Button $b))
                }
            }
        }
        'installed' {
            $items = $Script:ProgData['installed']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Atualizar lista.' }
            else {
                $q = $Script:UI['ProgSearch'].Text.Trim().ToLowerInvariant()
                $shown = 0
                foreach ($it in $items) {
                    if ($q -and -not ("$($it.Name) $($it.Publisher)".ToLowerInvariant().Contains($q))) { continue }
                    $shown++
                    if ($shown -gt 250) { break }
                    $btn = New-Object System.Windows.Controls.Button
                    $btn.Style = $Script:Window.FindResource('Ghost')
                    $btn.Content = 'Desinstalar'
                    $btn.Padding = New-AstraThickness 14 7 14 7
                    $btn.Margin = New-AstraThickness 12 0 0 0
                    $btn.VerticalAlignment = 'Center'
                    $btn.Tag = $it
                    $btn.Add_Click({ param($s, $e) Request-AstraUninstall $s.Tag })
                    $Script:ProgButtons += $btn
                    $parts = @()
                    if ($it.Publisher) { $parts += $it.Publisher }
                    if ($it.Version) { $parts += "v$($it.Version)" }
                    if ($it.Size -gt 0) { $parts += (Format-AstraSize $it.Size) }
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub ($parts -join '  ·  ') -Button $btn))
                }
                if ($shown -eq 0) { Add-AstraProgNote 'Nenhum programa encontrado com esse nome.' }
            }
        }
    }
    Update-AstraProgSelection
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

function Update-AstraProgSelection {
    $n = @($Script:ProgToggles | Where-Object { $_.IsChecked }).Count
    $Script:UI['ProgSelCount'].Text = if (@($Script:ProgToggles).Count -eq 0) { '' } elseif ($n -eq 1) { '1 selecionado' } else { "$n selecionados" }
    $Script:UI['BtnProgAction'].IsEnabled = ($n -gt 0) -and -not $Script:Job
}

function Invoke-AstraProgAction {
    $sel = @($Script:ProgToggles | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag })
    if ($sel.Count -eq 0) { return }
    switch ($Script:ProgTab) {
        'wu' { Show-AstraDialog -Title "Instalar $($sel.Count) atualização(ões) do Windows?" -OkText 'Instalar' -Glyph 0xE895 -Text 'O Astra liga o serviço do Windows Update, baixa e instala só as escolhidas, e depois deixa o serviço como estava. Pode levar vários minutos e algumas pedem reinício.' -Action @{ Kind = 'wuinstall'; Ids = $sel } }
        'update' { Show-AstraDialog -Title "Atualizar $($sel.Count) programa(s)?" -OkText 'Atualizar' -Glyph 0xE895 -Text 'Vão para a fila de downloads: o winget baixa a versão nova do site oficial (com o SHA-256 conferido) e instala em modo silencioso. Você acompanha o progresso em Baixar programas. Feche os programas que serão atualizados.' -Action @{ Kind = 'queue'; Ids = $sel; Upgrade = $true } }
        'runtimes' { Show-AstraDialog -Title "Instalar $($sel.Count) componente(s)?" -OkText 'Instalar' -Glyph 0xE896 -Text 'O winget baixa cada componente direto da Microsoft (ou do fabricante) e instala em modo silencioso. Pode levar alguns minutos.' -Action @{ Kind = 'winget'; Ids = $sel; Upgrade = $false } }
        'install' { Show-AstraDialog -Title "Instalar $($sel.Count) programa(s)?" -OkText 'Instalar' -Glyph 0xE896 -Text 'Vão para a fila de downloads: o winget baixa cada programa do site oficial (com o SHA-256 conferido) e instala em modo silencioso. Você acompanha o progresso em Baixar programas.' -Action @{ Kind = 'queue'; Ids = $sel; Upgrade = $false } }
        'bloat' { Show-AstraDialog -Title "Remover $($sel.Count) app(s) do Windows?" -OkText 'Remover' -Glyph 0xE74D -Text 'Os apps saem para todos os usuários e os dados locais deles vão para a Lixeira. Se sentir falta, reinstale pela Microsoft Store.' -Action @{ Kind = 'bloat'; Pkgs = $sel } }
    }
}

function Request-AstraUninstall {
    param($Program)
    Show-AstraDialog -Title "Desinstalar $($Program.Name)?" -OkText 'Desinstalar' -Glyph 0xE74D -Text 'O desinstalador do próprio programa vai abrir: siga os passos dele. Quando terminar, o Astra procura pastas, atalhos e registros que ficaram para trás e mostra a lista para você escolher o que apagar.' -Action @{ Kind = 'uninstall'; Program = $Program }
}

function Show-AstraLeftovers {
    param($Program, $Left)
    $items = @()
    foreach ($l in @($Left)) {
        $type = switch ($l.Type) { 'reg' { 'Registro' } 'file' { 'Atalho/arquivo' } default { 'Pasta' } }
        $sub = $type
        if ($l.Size -gt 0) { $sub += '  ·  ' + (Format-AstraSize $l.Size) }
        if ($l.Note) { $sub += '  ·  ' + $l.Note }
        elseif (-not $l.Exact) { $sub += '  ·  confira se é mesmo deste programa' }
        $items += @{ Key = $l.Path; Title = $l.Path; Sub = $sub; Checked = [bool]$l.Exact; Data = $l }
    }
    $Script:LeftoverMap = @{}
    foreach ($l in @($Left)) { $Script:LeftoverMap[$l.Path] = $l }
    Show-AstraPick -Title "Restos de $($Program.Name)" -Sub 'Marcados = nome igual ao do programa. Pastas vão para a Lixeira; chaves de registro são exportadas para um backup .reg antes de apagar.' -Items $items -OkText 'Apagar selecionados' -Danger -OnOk {
        param($Sel)
        $chosen = @($Sel | ForEach-Object { $Script:LeftoverMap[$_] } | Where-Object { $_ })
        if ($chosen.Count -eq 0) { return }
        Start-AstraJob -Code $Script:JobLeftovers -Arguments @(, [object[]]$chosen) -OnComplete {
            param($r)
            if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Limpeza concluída' -Text "$($r['Ok']) item(ns) removido(s). Pastas estão na Lixeira e o backup do registro em $($r['Backup'])." }
            Start-AstraProgScan 'installed'
        }
    }
}

# ---------------- Inicialização avançada ----------------
$Script:JobStartup = @'
@{ Items = @(Get-AstraAutoruns); Boot = (Get-AstraBootImpact) }
'@

function Start-AstraStartupLoad {
    $Script:UI['StartupTitle'].Text = 'Lendo tudo o que roda sozinho (pode levar alguns segundos)...'
    Start-AstraJob -Code $Script:JobStartup -OnComplete {
        param($r)
        if ($r) { $Script:StartupLoaded = $true; $Script:AutorunItems = @($r['Items']); $Script:BootImpact = $r['Boot']; Build-AstraStartupChips; Show-AstraStartupList }
    }
}

function Get-AstraAutorunKinds {
    return @(
        @{ Key = ''; Label = 'Tudo'; Glyph = 0xE71D }
        @{ Key = 'program'; Label = 'Programas'; Glyph = 0xE7E8 }
        @{ Key = 'task'; Label = 'Tarefas agendadas'; Glyph = 0xE823 }
        @{ Key = 'service'; Label = 'Serviços'; Glyph = 0xE912 }
        @{ Key = 'driver'; Label = 'Drivers'; Glyph = 0xE964 }
        @{ Key = 'advanced'; Label = 'Avançado'; Glyph = 0xE7BA }
    )
}

function Get-AstraVisibleAutoruns {
    $hide = [bool]$Script:UI['ChkHideMs'].IsChecked
    return @($Script:AutorunItems | Where-Object { -not ($hide -and $_.Microsoft -and -not $_.Suspicious) })
}

function Build-AstraStartupChips {
    $wp = $Script:UI['StartupChips']
    $wp.Children.Clear()
    $Script:StartupChipButtons = @{}
    $vis = Get-AstraVisibleAutoruns
    foreach ($k in (Get-AstraAutorunKinds)) {
        $n = if ($k.Key) { @($vis | Where-Object { $_.Kind -eq $k.Key }).Count } else { $vis.Count }
        if ($k.Key -and $n -eq 0) { continue }
        $b = New-Object System.Windows.Controls.Button
        $b.Content = "$($k.Label)  $n"
        $b.Tag = $k.Key
        $b.Style = $Script:Window.FindResource($(if ($k.Key -eq [string]$Script:StartupKind) { 'ChipOn' } else { 'Chip' }))
        $b.Margin = New-AstraThickness 0 0 8 6
        $b.Add_Click({ param($s, $e) $Script:StartupKind = [string]$s.Tag; Build-AstraStartupChips; Show-AstraStartupList })
        [void]$wp.Children.Add($b)
    }
}

function Show-AstraStartupList {
    $panel = $Script:UI['StartupPanel']
    $panel.Children.Clear()
    $Script:StartupToggles = @()
    $all = Get-AstraVisibleAutoruns
    $items = @($all | Where-Object { -not $Script:StartupKind -or $_.Kind -eq $Script:StartupKind } | Sort-Object { -not $_.Suspicious }, { $_.Kind }, { $_.Name })
    $on = @($all | Where-Object { $_.Enabled -and $_.Kind -in 'program', 'task', 'service' }).Count
    $Script:UI['StartupTitle'].Text = "$on itens ligados rodam sozinhos no seu PC"
    if ($Script:BootImpact -and $Script:BootImpact['Boot']) { $Script:UI['StartupTitle'].Text += "  ·  último boot medido pelo Windows: $('{0:N1}' -f ($Script:BootImpact['Boot'].Ms / 1000)) s" }
    if ($items.Count -eq 0) {
        $row = New-AstraRow
        $row.Child = New-AstraText -Text 'Nada nesta categoria.' -Color '#8A8A93'
        [void]$panel.Children.Add($row)
        return
    }
    $glyphs = @{}
    foreach ($k in (Get-AstraAutorunKinds)) { $glyphs[$k.Key] = $k.Glyph }
    foreach ($it in $items) {
        $tone = if ($it.Suspicious) { 'risk' } else { 'normal' }
        $row = New-AstraRow -Tone $tone
        $row.Padding = New-AstraThickness 16 10 16 10
        $g = New-AstraGrid @('auto', '1', 'auto')
        $ic = New-AstraIconTile -Glyph $glyphs[$it.Kind] -Color $(if ($it.Suspicious) { '#F87171' } else { '#A1A1AA' }) -Size 34
        $ic.Margin = New-AstraThickness 0 0 14 0
        [void]$g.Children.Add($ic)
        $mid = New-Object System.Windows.Controls.StackPanel
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        $line = New-Object System.Windows.Controls.WrapPanel
        [void]$line.Children.Add((New-AstraText -Text $it.Name -Size 14 -Bold))
        $tags = @()
        if ($it.Suspicious) { $tags += , @('verificar', '#F87171') }
        if ($it.Path -and -not $it.Exists -and $it.Kind -ne 'advanced') { $tags += , @('arquivo não existe', '#F87171') }
        elseif ($it.Exists -and $it.Signed -eq $false) { $tags += , @('sem assinatura', '#FACC15') }
        if ($it.Microsoft) { $tags += , @('Microsoft', '#71717A') }
        $bi = Get-AstraBootImpactFor $it
        if ($bi -and $bi.Avg -gt 0) { $tags += , @("atrasa o boot ~$('{0:N1}' -f ($bi.Avg / 1000)) s", $(if ($bi.Avg -ge 1000) { '#FACC15' } else { '#A1A1AA' })) }
        if (-not $it.CanToggle) { $tags += , @('somente leitura', '#71717A') }
        foreach ($tg0 in $tags) {
            $bd = New-AstraBadge -Text $tg0[0] -Hex $tg0[1]
            $bd.Margin = New-AstraThickness 8 1 0 0
            [void]$line.Children.Add($bd)
        }
        [void]$mid.Children.Add($line)
        $who = if ($it.Signer) { $it.Signer } elseif ($it.Company) { $it.Company } else { 'Fabricante desconhecido' }
        [void]$mid.Children.Add((New-AstraText -Text "$who  ·  $($it.Location)" -Size 12 -Color '#8A8A93' -Wrap))
        $cmd = New-AstraText -Text $it.Command -Size 11 -Color '#55555C'
        $cmd.TextTrimming = 'CharacterEllipsis'
        $cmd.ToolTip = $it.Command
        [void]$mid.Children.Add($cmd)
        if ($it.Note) { $nt = New-AstraText -Text $it.Note -Size 11 -Color $(if ($it.Suspicious) { '#FCA5A5' } else { '#71717A' }) -Wrap; $nt.Margin = New-AstraThickness 0 3 0 0; [void]$mid.Children.Add($nt) }
        [void]$g.Children.Add($mid)
        if ($it.CanToggle) {
            $tg = New-AstraToggle
            $tg.IsChecked = [bool]$it.Enabled
            $tg.Tag = $it
            $tg.Add_Click({
                param($sender, $e)
                $item = $sender.Tag
                $want = [bool]$sender.IsChecked
                try {
                    [void](Set-AstraAutorunEnabled -Item $item -Enabled $want)
                    $item.Enabled = $want
                    Write-AstraLog ("Inicialização: {0} {1}." -f $item.Name, $(if ($want) { 'religado' } else { 'desligado' })) 'OK'
                } catch {
                    $sender.IsChecked = -not $want
                    Write-AstraLog "Inicialização: não foi possível alterar $($item.Name): $($_.Exception.Message)" 'ERRO'
                    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível alterar' -Text $_.Exception.Message
                }
            })
            [System.Windows.Controls.Grid]::SetColumn($tg, 2)
            [void]$g.Children.Add($tg)
            $Script:StartupToggles += $tg
        }
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

# ---------------- Teste antes e depois ----------------
$Script:JobBench = @'
Invoke-AstraBenchmark
'@

function Build-AstraBenchCard {
    $card = New-AstraRow -Tone 'improve'
    $card.Padding = New-AstraThickness 20 18 20 18
    $card.Margin = New-AstraThickness 0 0 0 14
    $sp = New-Object System.Windows.Controls.StackPanel
    $hd = New-Object System.Windows.Controls.DockPanel
    $btns = New-Object System.Windows.Controls.StackPanel
    $btns.Orientation = 'Horizontal'
    [System.Windows.Controls.DockPanel]::SetDock($btns, 'Right')
    $b1 = New-Object System.Windows.Controls.Button
    $b1.Style = $Script:Window.FindResource('Ghost'); $b1.Content = 'Recomeçar'
    $b1.Add_Click({ Show-AstraDialog -Title 'Apagar os testes anteriores?' -OkText 'Recomeçar' -Glyph 0xE72C -Text 'O próximo teste vira o novo "Antes".' -Action @{ Kind = 'benchreset' } })
    $b2 = New-Object System.Windows.Controls.Button
    $b2.Style = $Script:Window.FindResource('Primary'); $b2.Content = 'Medir agora'; $b2.Margin = New-AstraThickness 0 0 0 0
    $b2.Add_Click({
        Show-AstraDialog -Title 'Medir o desempenho agora?' -OkText 'Medir' -Glyph 0xE9D9 -Text 'Leva cerca de 20 segundos. Para comparar de forma justa, feche jogos e programas pesados e meça sempre nas mesmas condições (de preferência logo depois de reiniciar).' -Action @{ Kind = 'bench' }
    })
    [void]$btns.Children.Add($b1); [void]$btns.Children.Add($b2)
    $Script:ToolButtons += $b1; $Script:ToolButtons += $b2
    [void]$hd.Children.Add($btns)
    $tx = New-Object System.Windows.Controls.StackPanel
    [void]$tx.Children.Add((New-AstraText -Text 'Teste antes e depois' -Size 16 -Bold))
    $sub = New-AstraText -Text 'Meça agora (Antes), otimize, reinicie e meça de novo (Depois). O Astra compara os números.' -Size 12 -Color '#9AA6C0' -Wrap
    $sub.Margin = New-AstraThickness 0 4 16 0
    [void]$tx.Children.Add($sub)
    [void]$hd.Children.Add($tx)
    [void]$sp.Children.Add($hd)
    $tbl = New-Object System.Windows.Controls.StackPanel
    $tbl.Margin = New-AstraThickness 0 14 0 0
    $Script:BenchTable = $tbl
    [void]$sp.Children.Add($tbl)
    $card.Child = $sp
    Update-AstraBenchTable @(Get-AstraBenchHistory)
    return $card
}

function Format-AstraBenchValue {
    param($V, [string]$Unit)
    if ($null -eq $V) { return 'n/d' }
    $s = if ([double]$V -ge 100) { '{0:N0}' -f [double]$V } else { '{0:N1}' -f [double]$V }
    if ($Unit) { return "$s $Unit" }
    return $s
}

function Update-AstraBenchTable {
    param($History)
    $tbl = $Script:BenchTable
    if (-not $tbl) { return }
    $tbl.Children.Clear()
    $h = @($History | Where-Object { $_ })
    if ($h.Count -eq 0) {
        [void]$tbl.Children.Add((New-AstraText -Text 'Nenhum teste ainda.' -Size 12 -Color '#71717A'))
        return
    }
    $first = $h[0]; $last = $h[$h.Count - 1]
    $two = $h.Count -gt 1
    $cols = if ($two) { @('2', '1', '1', '1') } else { @('2', '1') }
    $hdr = New-AstraGrid $cols
    $labels = if ($two) { @('', "Antes ($(([datetime]$first.time).ToString('dd/MM HH:mm')))", "Agora ($(([datetime]$last.time).ToString('dd/MM HH:mm')))", 'Diferença') } else { @('', "Antes ($(([datetime]$first.time).ToString('dd/MM HH:mm')))") }
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $t = New-AstraText -Text $labels[$i] -Size 10 -Bold -Color '#6B7FA8'
        [System.Windows.Controls.Grid]::SetColumn($t, $i)
        [void]$hdr.Children.Add($t)
    }
    $hdr.Margin = New-AstraThickness 0 0 0 6
    [void]$tbl.Children.Add($hdr)
    foreach ($m in (Get-AstraBenchMetrics)) {
        $a = $first.m.($m.Key); $b = $last.m.($m.Key)
        $row = New-AstraGrid $cols
        $row.Margin = New-AstraThickness 0 3 0 3
        $c0 = New-AstraText -Text $m.Label -Size 12 -Color '#D4D4D8'
        [void]$row.Children.Add($c0)
        $c1 = New-AstraText -Text (Format-AstraBenchValue $a $m.Unit) -Size 12 -Color '#A1A1AA'
        [System.Windows.Controls.Grid]::SetColumn($c1, 1); [void]$row.Children.Add($c1)
        if ($two) {
            $c2 = New-AstraText -Text (Format-AstraBenchValue $b $m.Unit) -Size 12 -Bold
            [System.Windows.Controls.Grid]::SetColumn($c2, 2); [void]$row.Children.Add($c2)
            $dtxt = '—'; $dcol = '#71717A'
            if ($null -ne $a -and $null -ne $b -and [double]$a -ne 0) {
                $pct = 100 * ([double]$b - [double]$a) / [double]$a
                $better = if ($m.Lower) { $pct -lt 0 } else { $pct -gt 0 }
                if ([math]::Abs($pct) -lt 2) { $dtxt = 'igual'; $dcol = '#71717A' }
                else {
                    $dtxt = ('{0}{1:N0}%' -f $(if ($pct -gt 0) { '+' } else { '' }), $pct) + $(if ($better) { '  melhor' } else { '  pior' })
                    $dcol = if ($better) { '#4ADE80' } else { '#F87171' }
                }
            }
            $c3 = New-AstraText -Text $dtxt -Size 12 -Bold -Color $dcol
            [System.Windows.Controls.Grid]::SetColumn($c3, 3); [void]$row.Children.Add($c3)
        }
        [void]$tbl.Children.Add($row)
    }
    if (-not $two) {
        $n = New-AstraText -Text 'Agora otimize, reinicie o PC e clique em Medir agora de novo para ver a comparação.' -Size 12 -Color '#9AA6C0' -Wrap
        $n.Margin = New-AstraThickness 0 10 0 0
        [void]$tbl.Children.Add($n)
    }
}

# ---------------- Temperaturas ----------------
function Update-AstraTemps {
    $t = $Script:Sync.Temps
    if (-not $t) { return }
    $fmt = { param($v) if ($null -eq $v) { '--' } else { "$v°" } }
    $col = { param($v) if ($null -eq $v) { '#ECECEE' } elseif ($v -ge 85) { '#F87171' } elseif ($v -ge 75) { '#FACC15' } else { '#ECECEE' } }
    $Script:UI['TempGpuText'].Text = & $fmt $t.Gpu
    $Script:UI['TempGpuText'].Foreground = New-AstraBrush (& $col $t.Gpu)
    $Script:UI['TempCpuText'].Text = & $fmt $t.Cpu
    $Script:UI['TempCpuText'].Foreground = New-AstraBrush (& $col $t.Cpu)
    $notes = @()
    if ($null -ne $t.GpuLoad) { $notes += "GPU em $($t.GpuLoad)% de uso" }
    if (-not $t.HasSmi) { $notes += 'GPU: leitura direta só em placas NVIDIA' }
    if ($null -eq $t.Cpu) { $notes += 'CPU: a placa-mãe não informa a temperatura ao Windows; para ver, instale o HWiNFO na aba Programas' }
    $Script:UI['TempSub'].Text = ($notes -join '. ')
    if ($null -ne $t.Gpu -or $null -ne $t.Cpu) {
        $parts = @()
        if ($null -ne $t.Gpu) { $parts += "GPU $($t.Gpu)°C" }
        if ($null -ne $t.Cpu) { $parts += "CPU $($t.Cpu)°C" }
        $Script:UI['LiveTemp'].Text = $parts -join ' · '
        $Script:UI['LiveTemp'].Visibility = 'Visible'
        $Script:UI['LiveTempSep'].Visibility = 'Visible'
    }
}

# ---------------- Tela de carregamento ----------------
$Script:JobBoot = @'
Write-AstraLog 'Inicialização: lendo informações do sistema...'
$sys = Get-AstraSystemInfo
$stats = Get-AstraStats
$diag = Invoke-AstraDiagnostics -Tweaks $AstraTweaks
@{ Sys = $sys; Stats = $stats; Diag = $diag }
'@

function Get-AstraSplashSteps {
    return @(
        @{ Key = 'informações do sistema'; Label = 'Lendo informações do sistema' }
        @{ Key = 'lendo status'; Label = 'Conferindo otimizações já ativas' }
        @{ Key = 'analisando hardware'; Label = 'Identificando hardware (disco, RAM, GPU)' }
        @{ Key = 'medindo arquivos'; Label = 'Medindo arquivos temporários' }
        @{ Key = 'programas de inicialização'; Label = 'Verificando programas de inicialização' }
        @{ Key = 'saúde do sistema'; Label = 'Checando atualizações, travamentos e antivírus' }
        @{ Key = 'configurações prejudiciais'; Label = 'Procurando configurações prejudiciais' }
    )
}

function Initialize-AstraSplash {
    $Script:SplashSteps = Get-AstraSplashSteps
    $Script:SplashRows = @()
    $Script:SplashIndex = -1
    $panel = $Script:UI['SplashSteps']
    $panel.Children.Clear()
    foreach ($s in $Script:SplashSteps) {
        $row = New-Object System.Windows.Controls.DockPanel
        $row.Margin = New-AstraThickness 0 4 0 4
        $ic = New-AstraText -Text ([string][char]0xE91F) -Size 10 -Color '#3A3A3F'
        $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $ic.Width = 22
        $ic.VerticalAlignment = 'Center'
        [void]$row.Children.Add($ic)
        $tx = New-AstraText -Text $s.Label -Size 13 -Color '#55555C'
        [void]$row.Children.Add($tx)
        [void]$panel.Children.Add($row)
        $Script:SplashRows += @{ Icon = $ic; Text = $tx }
    }
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 360, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(1100))))
    $anim.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $rot = $Script:UI['SplashSpinner'].RenderTransform
    $rot.BeginAnimation([System.Windows.Media.RotateTransform]::AngleProperty, $anim)
}

function Set-AstraSplashStep {
    param([int]$Index)
    if ($Index -le $Script:SplashIndex) { return }
    for ($i = 0; $i -lt $Script:SplashRows.Count; $i++) {
        $r = $Script:SplashRows[$i]
        if ($i -lt $Index) {
            $r.Icon.Text = [string][char]0xE73E; $r.Icon.Foreground = New-AstraBrush '#4ADE80'
            $r.Text.Foreground = New-AstraBrush '#8A8A93'
        } elseif ($i -eq $Index) {
            $r.Icon.Text = [string][char]0xE91F; $r.Icon.Foreground = New-AstraBrush '#F4F4F5'
            $r.Text.Foreground = New-AstraBrush '#ECECEE'
        }
    }
    $Script:SplashIndex = $Index
    $pct = [int](100 * $Index / $Script:SplashRows.Count)
    Set-AstraBarValue $Script:UI['SplashBar'] ([math]::Max(3, $pct)) 450
    $Script:UI['SplashPct'].Text = "$pct%"
    $Script:UI['SplashStep'].Text = $Script:SplashSteps[$Index].Label + '...'
}

function Update-AstraSplashFromLog {
    param([string]$Line)
    if ($Script:UI['SplashOverlay'].Visibility -ne 'Visible') { return }
    $l = $Line.ToLowerInvariant()
    for ($i = 0; $i -lt $Script:SplashSteps.Count; $i++) {
        if ($l.Contains($Script:SplashSteps[$i].Key)) { Set-AstraSplashStep $i; return }
    }
}

function Close-AstraSplash {
    foreach ($r in $Script:SplashRows) { $r.Icon.Text = [string][char]0xE73E; $r.Icon.Foreground = New-AstraBrush '#4ADE80'; $r.Text.Foreground = New-AstraBrush '#8A8A93' }
    Set-AstraBarValue $Script:UI['SplashBar'] 100 350
    $Script:UI['SplashPct'].Text = '100%'
    $Script:UI['SplashStep'].Text = 'Tudo pronto!'
    $fade = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(450))))
    $fade.BeginTime = [TimeSpan]::FromMilliseconds(500)
    $fade.Add_Completed({
        $Script:UI['SplashOverlay'].Visibility = 'Collapsed'
        $Script:UI['SplashSpinner'].RenderTransform.BeginAnimation([System.Windows.Media.RotateTransform]::AngleProperty, $null)
    })
    $Script:UI['SplashOverlay'].BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
}

function Start-AstraBoot {
    Initialize-AstraSplash
    Set-AstraSplashStep 0
    Start-AstraJob -Code $Script:JobBoot -OnComplete {
        param($r)
        if ($r) {
            $sys = $r['Sys']
            $Script:UI['InfoOs'].Text = $sys['Os']
            $Script:UI['InfoCpu'].Text = $sys['Cpu']
            $Script:UI['InfoGpu'].Text = $sys['Gpu']
            $Script:UI['InfoRam'].Text = "$($sys['RamGb']) GB"
            $Script:UI['CpuSub'].Text = $sys['Cpu']
            $Script:UI['PlanText'].Text = $sys['Plan']
            Update-AstraStatsView $r['Stats']
            if ($r['Diag']) { Show-AstraDiagResult $r['Diag'] }
        }
        Close-AstraSplash
        Start-AstraBadgeScan
    }
}

# ---------------- Janela ----------------
function Start-AstraGui {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    try { Initialize-AstraNative } catch { Write-AstraLog "Monitor ao vivo indisponível: $($_.Exception.Message)" 'AVISO' }
    $Script:HasNative = [bool]('AstraNative' -as [type])

    [xml]$xml = $AstraXaml
    $Script:Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xml))
    $Script:UI = @{}
    foreach ($node in $xml.SelectNodes('//*[@Name]')) { $Script:UI[$node.Name] = $Script:Window.FindName($node.Name) }
    $Script:UndoButtons = @()
    $Script:Job = $null
    $Script:ActiveCategory = ''
    $Script:TweakSort = 'cat'
    $Script:Density = 'normal'
    $Script:LastStatus = $null
    $Script:SuppressToggle = $false
    $Script:CpuHist = New-Object System.Collections.Generic.List[double]
    $Script:RamHist = New-Object System.Collections.Generic.List[double]
    $Script:LiveTick = 0
    $Script:DiagRan = $false
    $Script:DiagStale = $false
    $Script:DiagChecks = @{}
    $Script:DiagButtons = @()
    $Script:StartupLoaded = $false
    $Script:StartupToggles = @()
    $Script:ToolButtons = @()
    $Script:Pending = @{}
    $Script:AppliedIds = @()
    $Script:CurrentPage = ''
    $Script:LastScore = $null
    $Script:CountUps = @{}
    $Script:RestorePref = $false
    $Script:ProgData = @{ update = $null; bloat = $null; installed = $null; runtimes = $null; drivers = $null; wu = $null; search = @() }
    $Script:ProgTab = 'update'
    $Script:ProgInit = $false
    $Script:ProgToggles = @()
    $Script:ProgButtons = @()
    $Script:AutorunItems = @()
    $Script:StartupKind = ''
    $Script:PickToggles = @()
    $Script:Sync.Stop = $false
    $cfg = Get-AstraUiSettings
    if ($cfg -and $cfg.PSObject.Properties['restorePoint']) { $Script:RestorePref = [bool]$cfg.restorePoint }
    $Script:UI['VersionText'].Text = "Versão $AstraVersion  ·  MIT"

    # Maximizar sem cobrir a barra de tarefas
    $Script:Window.MaxHeight = [System.Windows.SystemParameters]::WorkArea.Height + 14

    Build-AstraCategoryChips
    Build-AstraTweakList
    Build-AstraCleanList
    Build-AstraHistory
    Build-AstraTools
    Build-AstraProgTabs
    Initialize-AstraV10
    Initialize-AstraV11
    Initialize-AstraV12
    Initialize-AstraV15
    Initialize-AstraV16
    Initialize-AstraFixs
    Initialize-AstraSearch

    # Janela
    $Script:UI['BtnMin'].Add_Click({ $Script:Window.WindowState = 'Minimized' })
    $Script:UI['BtnMax'].Add_Click({
        $Script:Window.WindowState = if ($Script:Window.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' }
    })
    $Script:UI['BtnClose'].Add_Click({ $Script:Window.Close() })
    $Script:Window.Add_StateChanged({
        $max = $Script:Window.WindowState -eq 'Maximized'
        $Script:UI['RootBorder'].BorderThickness = if ($max) { New-AstraThickness 7 7 7 7 } else { New-AstraThickness 1 1 1 1 }
        $Script:UI['RootBorder'].BorderBrush = New-AstraBrush $(if ($max) { '#0B0B0C' } else { '#202023' })
        $Script:UI['BtnMax'].Content = [string][char]$(if ($max) { 0xE923 } else { 0xE922 })
    })

    # Navegação
    $Script:UI['NavDashboard'].Add_Checked({ Show-AstraPage 'Dashboard' })
    $Script:UI['NavDiag'].Add_Checked({ Show-AstraPage 'Diag' })
    $Script:UI['NavTweaks'].Add_Checked({ Show-AstraPage 'Tweaks' })
    $Script:UI['NavClean'].Add_Checked({ Show-AstraPage 'Clean' })
    $Script:UI['NavStartup'].Add_Checked({ Show-AstraPage 'Startup' })
    $Script:UI['NavTools'].Add_Checked({ Show-AstraPage 'Tools' })
    $Script:UI['NavRisk'].Add_Checked({ Show-AstraPage 'Risk' })
    $Script:UI['NavPrograms'].Add_Checked({ Show-AstraPage 'Programs' })
    $Script:UI['BtnProgAction'].Add_Click({ Invoke-AstraProgAction })
    $Script:UI['ProgSearch'].Add_TextChanged({
        $Script:UI['ProgSearchHint'].Visibility = if ($Script:UI['ProgSearch'].Text) { 'Collapsed' } else { 'Visible' }
        if ($Script:ProgTab -eq 'installed') { Show-AstraProgList }
    })
    $Script:UI['ProgSearch'].Add_KeyDown({
        param($s, $e)
        if ($e.Key -ne 'Return' -or $Script:ProgTab -ne 'install' -or $Script:Job) { return }
        $q = $Script:UI['ProgSearch'].Text.Trim()
        if (-not $q) { return }
        Start-AstraJob -Code $Script:JobWingetSearch -Arguments @(, $q) -OnComplete {
            param($r)
            $Script:ProgData['search'] = if ($r) { @($r['Items']) } else { @() }
            if (@($Script:ProgData['search']).Count -eq 0) { Write-AstraLog 'Busca no winget: nada encontrado.' 'AVISO' }
            if ($Script:ProgTab -eq 'install') { Show-AstraProgList }
        }
    })
    $Script:UI['ChkHideMs'].Add_Click({ if ($Script:StartupLoaded) { Build-AstraStartupChips; Show-AstraStartupList } })
    $Script:UI['PickCancel'].Add_Click({ Close-AstraPick })
    $Script:UI['PickAll'].Add_Click({
        $on = @($Script:PickToggles | Where-Object { -not $_.IsChecked }).Count -gt 0
        foreach ($t in $Script:PickToggles) { $t.IsChecked = $on }
    })
    $Script:UI['PickOk'].Add_Click({
        $sel = @($Script:PickToggles | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
        Close-AstraPick
        $cb = $Script:PickOnOk
        $Script:PickOnOk = $null
        if ($cb) { & $cb $sel }
    })
    $Script:UI['BtnExportCfg'].Add_Click({ Export-AstraConfig })
    $Script:UI['BtnImportCfg'].Add_Click({ Import-AstraConfig })
    $Script:UI['LivePill'].Add_MouseLeftButtonUp({ Show-AstraPage 'Dashboard' })
    $Script:UI['BtnStartupRefresh'].Add_Click({ Start-AstraStartupLoad })
    $Script:UI['NavHistory'].Add_Checked({ Show-AstraPage 'History' })

    # Diálogo
    $Script:UI['DialogOk'].Add_Click({
        $Script:UI['DialogOverlay'].Visibility = 'Collapsed'
        $a = $Script:DialogAction
        $Script:DialogAction = $null
        if ($a -and $Script:UI['DialogRestoreBox'].Visibility -eq 'Visible') {
            $a.RestorePoint = [bool]$Script:UI['DialogRestore'].IsChecked
            if ($Script:RestorePref -ne $a.RestorePoint) { $Script:RestorePref = $a.RestorePoint; Save-AstraUiSettings }
        }
        if ($a) { Invoke-AstraDialogAction $a }
    })
    $Script:UI['DialogCancel'].Add_Click({
        $Script:UI['DialogOverlay'].Visibility = 'Collapsed'
        $Script:DialogAction = $null
    })

    # Log
    $Script:UI['BtnLog'].Add_Click({
        $d = $Script:UI['LogDrawer']
        $d.Visibility = if ($d.Visibility -eq 'Visible') { 'Collapsed' } else { 'Visible' }
    })
    $Script:UI['BtnLogClose'].Add_Click({ $Script:UI['LogDrawer'].Visibility = 'Collapsed' })

    # Painel
    $Script:UI['BtnQuickOptimize'].Add_Click({
        $st = $Script:LastStatus
        $ids = @($Script:Tweaks | Where-Object { (@($_.presets) -contains 'recomendado') -and -not ($st -and $st[$_.id]) } | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) {
            Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Ótimo' -Title 'Tudo em ordem' -Text 'Todas as otimizações recomendadas já estão ativas. Veja a aba Otimizações para ajustes extras, como o perfil Gamer.'
            return
        }
        $rp = [bool]$Script:RestorePref
        $extra = ''
        Show-AstraDialog -Title "Aplicar $($ids.Count) otimizações recomendadas?" -OkText 'Otimizar' -Text ("O estado atual de cada item será salvo para você poder desfazer depois." + $extra) -Action @{ Kind = 'apply'; Ids = $ids; RestorePoint = $rp }
    })
    $Script:UI['BtnQuickClean'].Add_Click({ Show-AstraPage 'Diag'; if ($Script:DiagRan) { Start-AstraDiag } })
    $Script:UI['BtnDiagRun'].Add_Click({ Start-AstraDiag })
    $Script:UI['BtnDiagApply'].Add_Click({
        $ids = @($Script:DiagChecks.Keys | Where-Object { $Script:DiagChecks[$_].IsChecked })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Marque as recomendações que você quer aplicar.'; return }
        $rp = [bool]$Script:RestorePref
        $extra = ''
        Show-AstraDialog -Title "Corrigir $($ids.Count) item(ns)?" -OkText 'Corrigir' -Text ('O estado atual de cada item será salvo para você poder desfazer depois.' + $extra) -Action @{ Kind = 'apply'; Ids = $ids; RestorePoint = $rp }
    })
    $Script:UI['TogglePower'].Add_Click({
        if ($Script:SuppressToggle) { return }
        if ($Script:UI['TogglePower'].IsChecked) { Invoke-AstraDialogAction @{ Kind = 'apply'; Ids = @('power-ultimate'); RestorePoint = $false } }
        else { Invoke-AstraDialogAction @{ Kind = 'undo'; Ids = @('power-ultimate') } }
    })

    # Otimizações
    $Script:UI['SearchBox'].Add_TextChanged({
        $Script:UI['SearchHint'].Visibility = if ($Script:UI['SearchBox'].Text) { 'Collapsed' } else { 'Visible' }
        Update-AstraTweakLayout
    })
    $Script:UI['BtnPresetRec'].Add_Click({ Set-AstraPreset 'recomendado' })
    $Script:UI['BtnPresetGamer'].Add_Click({ Set-AstraPreset 'gamer' })
    $Script:UI['BtnSortDefault'].Add_Click({ Set-AstraTweakSort 'cat' })
    $Script:UI['BtnSortPerf'].Add_Click({ Set-AstraTweakSort 'perf' })
    $Script:UI['BtnDensity'].Add_Click({ Set-AstraDensity $(if ($Script:Density -eq 'compact') { 'normal' } else { 'compact' }) })
    $Script:UI['BtnApply'].Add_Click({ Invoke-AstraApplyPending })
    $Script:UI['BtnRiskApply'].Add_Click({ Invoke-AstraApplyPending })
    $Script:UI['BtnDiscard'].Add_Click({ Clear-AstraPending })
    $Script:UI['BtnRiskDiscard'].Add_Click({ Clear-AstraPending })

    # Limpeza
    $Script:UI['BtnScan'].Add_Click({ Start-AstraScan })
    $Script:UI['BtnClean'].Add_Click({
        $ids = @($Script:CleanItems.Keys | Where-Object { $Script:CleanItems[$_].Check.IsChecked })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Selecione ao menos um item para limpar.'; return }
        Show-AstraDialog -Title "Limpar $($ids.Count) item(ns)?" -OkText 'Limpar' -Glyph 0xE74D -Text 'Os arquivos serão apagados e isso não pode ser desfeito. Arquivos em uso são ignorados.' -Action @{ Kind = 'clean'; Ids = $ids }
    })

    # Histórico
    $Script:UI['BtnUndoAll'].Add_Click({
        $ids = @((Get-AstraState).applied | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada para desfazer' -Text 'O Astra ainda não aplicou nenhuma otimização.'; return }
        Show-AstraDialog -Title "Desfazer todas as $($ids.Count) otimizações?" -OkText 'Desfazer tudo' -Glyph 0xE7A7 -Text 'Tudo o que o Astra mudou volta ao estado anterior do seu PC.' -Action @{ Kind = 'undo'; Ids = $ids }
    })
    $Script:UI['BtnOpenData'].Add_Click({ Start-Process explorer.exe (Get-AstraDataPath) })
    $Script:UI['BtnRestoreUI'].Add_Click({ Start-Process rstrui.exe })

    $Script:Window.Add_Closing({
        param($s, $e)
        $dlActive = 0
        if ($Script:Sync.DlItems) { $dlActive = @($Script:Sync.DlItems | Where-Object { $_.State -in 'baixando', 'verificando', 'instalando' }).Count }
        if ($dlActive -gt 0 -and -not $Script:CloseAnyway) {
            $Script:CloseAnyway = $true
            Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Downloads em andamento' -Text 'Ainda tem download ou instalação rodando. Espere terminar (veja em Baixar programas) ou feche de novo para cancelar.'
            $e.Cancel = $true
            return
        }
        if ($Script:Job -and $Script:UI['SplashOverlay'].Visibility -ne 'Visible') {
            Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Aguarde terminar' -Text 'Há uma tarefa em andamento. Feche depois que ela terminar, para não deixar alterações pela metade.'
            $e.Cancel = $true
        }
    })

    $Script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $Script:Timer.Interval = [TimeSpan]::FromMilliseconds(200)
    $Script:Timer.Add_Tick({ Invoke-AstraUiTick; Invoke-AstraV10Tick; Update-AstraProcView })
    $Script:Timer.Start()

    if ($Script:HasNative) { [void][AstraNative]::CpuPercent() }
    $Script:LiveTimer = New-Object System.Windows.Threading.DispatcherTimer
    $Script:LiveTimer.Interval = [TimeSpan]::FromMilliseconds(1000)
    $Script:LiveTimer.Add_Tick({ Update-AstraLiveStats; Update-AstraTemps })
    $Script:LiveTimer.Start()
    $Script:Window.Add_ContentRendered({ Update-AstraLiveStats })
    $Script:Window.Add_Loaded({ Show-AstraPage 'Dashboard' })

    $Script:UI['BtnSplashClose'].Add_Click({ $Script:Window.Close() })

    Write-AstraLog "Astra Cleaner Optimizations v$AstraVersion iniciado. Dados em $(Get-AstraDataPath)"
    Start-AstraBoot

    Start-AstraTempMonitor
    [void]$Script:Window.ShowDialog()
    Stop-AstraTempMonitor
    Stop-AstraDownloadWorker
    Stop-AstraProcMonitor
    $Script:Timer.Stop()
    $Script:LiveTimer.Stop()
}
# ===== src\ui\GuiV10.ps1 =====
# Astra Cleaner Optimizations - telas da v1.0: central de downloads, fila, Windows Update, ferramentas novas, kit pós-formatação e contadores do menu

# ---------------- Contadores no menu ----------------
function Set-AstraNavBadge {
    param([string]$Name, [string]$Text, [string]$Bg = '#1E3A8A', [string]$Fg = '#DBEAFE', [string]$Tip = '')
    $b = $Script:UI["Badge$Name"]
    if (-not $b) { return }
    $t = $Script:UI["Badge${Name}Text"]
    if (-not $Text) { $b.Visibility = 'Collapsed'; $b.Tag = $null; return }
    $changed = ([string]$b.Tag) -ne $Text -or $b.Visibility -ne 'Visible'
    $t.Text = $Text
    $b.Background = New-AstraBrush $Bg
    $t.Foreground = New-AstraBrush $Fg
    $b.ToolTip = $(if ($Tip) { $Tip } else { $null })
    $b.Visibility = 'Visible'
    $b.Tag = $Text
    if ($changed) {
        $pop = New-Object System.Windows.Media.Animation.DoubleAnimation(0.4, 1, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(380))))
        $pop.EasingFunction = New-AstraEase 'Back'
        $b.RenderTransform.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $pop)
        $b.RenderTransform.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $pop)
    }
}

function Update-AstraNavBadges {
    # Programas: atualizações do winget + do Windows Update
    $up = if ($null -ne $Script:ProgData['update']) { @($Script:ProgData['update']).Count } else { 0 }
    $wu = if ($null -ne $Script:ProgData['wu']) { @($Script:ProgData['wu']).Count } else { 0 }
    $n = $up + $wu
    Set-AstraNavBadge 'Programs' $(if ($n -gt 0) { [string]$n } else { '' }) -Tip "$up programa(s) e $wu atualização(ões) do Windows disponíveis"
    # Downloads: o que está baixando agora, senão o que falta/está velho
    $active = 0
    if ($Script:Sync.DlItems) { $active = @($Script:Sync.DlItems | Where-Object { $_.State -in 'fila', 'baixando', 'verificando', 'instalando' }).Count }
    if ($active -gt 0) { Set-AstraNavBadge 'Downloads' ([string][char]0x2193 + " $active") -Bg '#14532D' -Fg '#BBF7D0' -Tip "$active download(s) em andamento" }
    elseif ($Script:DlData) {
        $miss = @($Script:DlData | Where-Object { ($_.Rec -and $_.Status -eq 'missing') -or $_.Status -eq 'outdated' }).Count
        Set-AstraNavBadge 'Downloads' $(if ($miss -gt 0) { [string]$miss } else { '' }) -Bg '#422006' -Fg '#FDE68A' -Tip 'Recomendados que faltam e itens com versão nova'
    } else { Set-AstraNavBadge 'Downloads' '' }
}

# Verificação em segundo plano ao abrir o app (não trava as outras tarefas)
$Script:AstraBadgeScript = @'
$res = @{}
try { if ((Test-AstraWinget).State -eq 'ok') { $res.Update = @(Get-AstraWingetUpgrades) } } catch { }
try { $res.Dl = Get-AstraDownloadStatus } catch { }
$AstraSync.BadgeData = $res
'@

function Start-AstraBadgeScan {
    try {
        $rs = New-AstraRunspace
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraBadgeScript)
        $Script:BadgeJob = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { }
}

function Receive-AstraBadgeScan {
    $j = $Script:BadgeJob
    if (-not $j -or -not $j.Handle.IsCompleted) { return }
    $Script:BadgeJob = $null
    try { [void]$j.PS.EndInvoke($j.Handle) } catch { }
    try { $j.PS.Dispose(); $j.RS.Dispose() } catch { }
    $d = $Script:Sync.BadgeData
    if (-not $d -or -not $d['Dl']) { if ($Script:DlLoading -and -not $Script:Job) { $Script:DlLoading = $false; Start-AstraDlScan } }
    if (-not $d) { return }
    if ($null -ne $d['Update'] -and $null -eq $Script:ProgData['update']) { $Script:ProgData['update'] = @($d['Update']) }
    if ($d['Dl'] -and -not $Script:DlData) { $Script:DlLoading = $false; Set-AstraDlData $d['Dl'] }
    Update-AstraNavBadges
}

# ---------------- Central de downloads ----------------
function Get-AstraDlCats { return @('Todos', 'Drivers', 'Componentes', 'Jogos', 'Programas', 'Ferramentas') }
function Get-AstraDlStatusDefs {
    return @(
        @{ Key = 'all'; Label = 'Tudo' }
        @{ Key = 'missing'; Label = 'Não instalados' }
        @{ Key = 'outdated'; Label = 'Com versão nova' }
        @{ Key = 'installed'; Label = 'Instalados' }
    )
}

function Set-AstraDlData {
    param($R)
    $Script:DlData = @($R['Items'])
    $Script:DlWinget = [bool]$R['Winget']
    $Script:DlMap = @{}
    foreach ($it in $Script:DlData) { $Script:DlMap[$it.Key] = $it }
    if ($Script:CurrentPage -eq 'Downloads') { Build-AstraDlFilters; Show-AstraDlList }
}

function Get-AstraDlCatGlyph {
    param([string]$Cat)
    switch ($Cat) { 'Todos' { 0xE8FD } 'Drivers' { 0xE964 } 'Componentes' { 0xE74C } 'Jogos' { 0xE7FC } 'Programas' { 0xE71D } 'Ferramentas' { 0xE90F } default { 0 } }
}

# Conteúdo de um filtro: ícone + nome + contador em "pílula"
function New-AstraChipContent {
    param([int]$Glyph = 0, [string]$Text, [int]$Count = -1, [bool]$On = $false)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    if ($Glyph) {
        $ic = New-Object System.Windows.Controls.TextBlock
        $ic.Text = [string][char]$Glyph
        $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $ic.FontSize = 12
        $ic.VerticalAlignment = 'Center'
        $ic.Margin = New-AstraThickness 0 0 7 0
        [void]$sp.Children.Add($ic)
    }
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.VerticalAlignment = 'Center'
    [void]$sp.Children.Add($t)
    if ($Count -ge 0) {
        $pill = New-Object System.Windows.Controls.Border
        $pill.CornerRadius = New-Object System.Windows.CornerRadius(8)
        $pill.Background = New-AstraBrush $(if ($On) { '#26262A' } else { '#26262B' })
        $pill.Padding = New-AstraThickness 6 0 6 1
        $pill.Margin = New-AstraThickness 7 0 0 0
        $pill.VerticalAlignment = 'Center'
        $ct = New-Object System.Windows.Controls.TextBlock
        $ct.Text = [string]$Count
        $ct.FontSize = 11
        $ct.FontWeight = [System.Windows.FontWeights]::SemiBold
        $ct.Foreground = New-AstraBrush $(if ($On) { '#F4F4F5' } else { '#9A9AA3' })
        $pill.Child = $ct
        [void]$sp.Children.Add($pill)
    }
    return $sp
}

function Build-AstraDlFilters {
    $wp = $Script:UI['DlCats']
    $wp.Children.Clear()
    foreach ($c in (Get-AstraDlCats)) {
        $n = if ($Script:DlData) { if ($c -eq 'Todos') { @($Script:DlData).Count } else { @($Script:DlData | Where-Object { $_.Cat -eq $c }).Count } } else { 0 }
        $b = New-Object System.Windows.Controls.Button
        $on = ($Script:DlCat -eq $c)
        $b.Content = New-AstraChipContent -Glyph (Get-AstraDlCatGlyph $c) -Text $c -Count $(if ($Script:DlData) { $n } else { -1 }) -On $on
        $b.Tag = $c
        $b.Style = $Script:Window.FindResource($(if ($on) { 'ChipOn' } else { 'Chip' }))
        $b.Add_Click({ param($s, $e) $Script:DlCat = [string]$s.Tag; Build-AstraDlFilters; Show-AstraDlList })
        [void]$wp.Children.Add($b)
    }
    $ws = $Script:UI['DlStatusChips']
    $ws.Children.Clear()
    foreach ($d in (Get-AstraDlStatusDefs)) {
        $b = New-Object System.Windows.Controls.Button
        $n = if ($Script:DlData -and $d.Key -ne 'all') { @($Script:DlData | Where-Object { ($Script:DlCat -eq 'Todos' -or $_.Cat -eq $Script:DlCat) -and $_.Status -eq $d.Key }).Count } else { -1 }
        $on = ($Script:DlStatus -eq $d.Key)
        $b.Content = New-AstraChipContent -Text $d.Label -Count $n -On $on
        $b.Tag = $d.Key
        $b.Style = $Script:Window.FindResource($(if ($on) { 'ChipOn' } else { 'Chip' }))
        $b.Padding = New-AstraThickness 11 4 11 4
        $b.FontSize = 12
        $b.Add_Click({ param($s, $e) $Script:DlStatus = [string]$s.Tag; Build-AstraDlFilters; Show-AstraDlList })
        [void]$ws.Children.Add($b)
    }
}

function Start-AstraDlScan {
    if ($Script:Job) { return }
    $Script:DlLoading = $true
    Show-AstraDlList
    Start-AstraJob -Code $Script:JobDlStatus -OnComplete {
        param($r)
        $Script:DlLoading = $false
        if ($r) { Set-AstraDlData $r } else { Show-AstraDlList }
        Update-AstraNavBadges
    }
}

$Script:JobDlStatus = @'
Get-AstraDownloadStatus
'@

function Add-AstraPanelHeader {
    param($Panel, [string]$Text)
    $h = New-AstraText -Text $Text.ToUpper() -Size 10 -Bold -Color '#6B7FA8'
    $h.Margin = New-AstraThickness 4 12 0 6
    [void]$Panel.Children.Add($h)
}

function Add-AstraPanelNote {
    param($Panel, [string]$Text, [string]$Color = '#8A8A93')
    $row = New-AstraRow
    $row.Child = New-AstraText -Text $Text -Color $Color -Wrap
    [void]$Panel.Children.Add($row)
}

function New-AstraDlButton {
    param([string]$Text, [string]$Style = 'Ghost', $Tag = $null, [scriptblock]$OnClick)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource($Style)
    $b.Content = $Text
    $b.Padding = New-AstraThickness 14 7 14 7
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.Tag = $Tag
    $b.Add_Click($OnClick)
    return $b
}

# Botão de engrenagem (⚙) que abre um painel escuro de opções ao lado do card.
# $Items: cada item é @{ Text; Sub; Checkable; Checked; ToolTip; OnToggle (checkbox); OnClick (ação) }
function New-AstraGearButton {
    param([object[]]$Items, [string]$Title = 'Opções')
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource('Ghost')
    $tb = New-AstraText -Text ([string][char]0xE713) -Size 15 -Color '#D4D4D8'
    $tb.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $b.Content = $tb
    $b.Padding = New-AstraThickness 9 7 9 7
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.ToolTip = $Title

    $pop = New-Object System.Windows.Controls.Primitives.Popup
    $pop.PlacementTarget = $b
    $pop.Placement = 'Bottom'
    $pop.StaysOpen = $false
    $pop.AllowsTransparency = $true
    $pop.HorizontalOffset = -260
    $pop.VerticalOffset = 6

    $card = New-Object System.Windows.Controls.Border
    $card.Background = New-AstraBrush '#1C1C1F'
    $card.BorderBrush = New-AstraBrush '#333339'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $card.Padding = New-AstraThickness 16 14 16 14
    $card.MaxWidth = 300
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-AstraText -Text $Title -Size 12 -Bold -Color '#8A8A93'))
    foreach ($it in $Items) {
        if ($it.Checkable) {
            $cb = New-Object System.Windows.Controls.CheckBox
            $cb.Content = [string]$it.Text
            $cb.Foreground = New-AstraBrush '#ECECEE'
            $cb.Margin = New-AstraThickness 0 12 0 0
            $cb.IsChecked = [bool]$it.Checked
            if ($it.ToolTip) { $cb.ToolTip = [string]$it.ToolTip }
            if ($it.OnToggle) { $cb.Add_Click($it.OnToggle) }
            [void]$sp.Children.Add($cb)
            if ($it.Sub) { $t = New-AstraText -Text ([string]$it.Sub) -Size 11 -Color '#8A8A93' -Wrap; $t.Margin = New-AstraThickness 24 3 0 0; [void]$sp.Children.Add($t) }
        } else {
            $ab = New-AstraDlButton ([string]$it.Text) 'Ghost' $null $it.OnClick
            $ab.Margin = New-AstraThickness 0 12 0 0
            $ab.HorizontalAlignment = 'Left'
            [void]$sp.Children.Add($ab)
            if ($it.Sub) { $t = New-AstraText -Text ([string]$it.Sub) -Size 11 -Color '#8A8A93' -Wrap; $t.Margin = New-AstraThickness 2 3 0 0; [void]$sp.Children.Add($t) }
        }
    }
    $card.Child = $sp
    $pop.Child = $card
    $b.Tag = $pop
    $b.Add_Click({ param($s, $e) $s.Tag.IsOpen = -not [bool]$s.Tag.IsOpen })
    return $b
}

function New-AstraDlRow {
    param($It)
    $row = New-AstraRow -Tone $(if ($It.Status -eq 'outdated') { 'improve' } else { 'normal' })
    $row.Padding = New-AstraThickness 16 10 16 10
    $g = New-AstraGrid @('1', 'auto')
    $mid = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    $t1 = New-AstraText -Text $It.Name -Size 14 -Bold
    [void]$wl.Children.Add($t1)
    $badges = @()
    switch ($It.Status) {
        'installed' { $badges += , @('Instalado', '#4ADE80') }
        'outdated' { $badges += , @("Versão nova$(if ($It.Latest) { ": $($It.Latest)" })", '#FACC15') }
        default { if ($It.Method -ne 'link') { $badges += , @('Não instalado', '#A1A1AA') } }
    }
    if ($It.Rec -and $It.Status -eq 'missing') { $badges += , @('Recomendado', '#93C5FD') }
    if ($It.Method -eq 'amdchipset' -or ($It.Method -eq 'winget' -and $It.Url -and -not $Script:DlWinget)) { $badges += , @('Direto do fabricante · assinatura conferida', '#86EFAC', 'O Astra baixa do site oficial e só abre o instalador se a assinatura digital do fabricante for válida.') }
    elseif ($It.Method -eq 'winget') { $badges += , @('winget · SHA-256 conferido', '#86EFAC', 'O winget baixa do site oficial e confere o código SHA-256 do instalador com o publicado no catálogo da Microsoft antes de instalar.') }
    elseif ($It.Method -eq 'link') { $badges += , @('Site oficial', '#A1A1AA') }
    foreach ($bg in $badges) {
        $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]
        $bd.Margin = New-AstraThickness 8 1 0 0
        $bd.VerticalAlignment = 'Center'
        if ($bg.Count -gt 2) { $bd.ToolTip = $bg[2] }
        [void]$wl.Children.Add($bd)
    }
    [void]$mid.Children.Add($wl)
    if ($It.Desc) { [void]$mid.Children.Add((New-AstraText -Text $It.Desc -Size 12 -Color '#8A8A93' -Wrap)) }
    $sub2 = @()
    if ($It.Version) { $sub2 += "instalado: $($It.Version)" }
    if ($It.Winget) { $sub2 += $It.Winget }
    if ($sub2.Count) { $s2 = New-AstraText -Text ($sub2 -join '  ·  ') -Size 11 -Color '#55555C'; $s2.TextTrimming = 'CharacterEllipsis'; [void]$mid.Children.Add($s2) }
    [void]$g.Children.Add($mid)
    $right = New-Object System.Windows.Controls.StackPanel
    $right.Orientation = 'Horizontal'
    $right.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($right, 1)
    if ($It.Method -eq 'link') {
        [void]$right.Children.Add((New-AstraDlButton 'Abrir site oficial' 'Ghost' $It.Url { param($s, $e) Start-Process $s.Tag }))
    } else {
        if ($It.Open -and $It.Status -ne 'missing') { [void]$right.Children.Add((New-AstraDlButton 'Abrir' 'Ghost' $It.Open { param($s, $e) Open-AstraInstalledTool $s.Tag })) }
        $tg = New-AstraToggle
        $tg.Tag = $It.Key
        $tg.IsChecked = [bool]$Script:DlSel[$It.Key]
        $tg.Add_Click({ param($s, $e) $Script:DlSel[[string]$s.Tag] = [bool]$s.IsChecked; Update-AstraDlSelection })
        [void]$right.Children.Add($tg)
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) if ($e.OriginalSource -is [System.Windows.Controls.Button]) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; $Script:DlSel[[string]$s.Tag.Tag] = [bool]$s.Tag.IsChecked; Update-AstraDlSelection })
    }
    [void]$g.Children.Add($right)
    $row.Child = $g
    return $row
}

function Open-AstraInstalledTool {
    param([string]$Exe)
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $f = Get-ChildItem -LiteralPath $root -Filter $Exe -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return }
    }
    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não encontrei o programa' -Text "Não achei $Exe nas pastas de programas. Procure no Menu Iniciar."
}

function Show-AstraDlList {
    $panel = $Script:UI['DlPanel']
    $panel.Children.Clear()
    if ($Script:DlLoading -and -not $Script:DlData) { Add-AstraPanelNote $panel 'Verificando o que já está instalado e se há versões novas (pode levar até 1 minuto)...'; Update-AstraDlSelection; return }
    if (-not $Script:DlData) { Add-AstraPanelNote $panel 'Clique em Verificar de novo.'; Update-AstraDlSelection; return }
    if ($Script:DlLoading) { Add-AstraPanelNote $panel 'Atualizando a lista...' }
    if (-not $Script:DlWinget) { Add-AstraPanelNote $panel 'O winget não está funcionando, então só os itens com download direto vão funcionar. Abra Programas e use Instalar winget para liberar todo o catálogo.' '#FACC15' }
    if ($Script:DlCat -eq 'Drivers') { Add-AstraDriverTools $panel }
    $q = $Script:UI['DlSearch'].Text.Trim().ToLowerInvariant()
    $items = @($Script:DlData | Where-Object {
            ($Script:DlCat -eq 'Todos' -or $_.Cat -eq $Script:DlCat) -and
            ($Script:DlStatus -eq 'all' -or $_.Status -eq $Script:DlStatus) -and
            (-not $q -or "$($_.Name) $($_.Group) $($_.Winget) $($_.Desc)".ToLowerInvariant().Contains($q))
        })
    $order = @{ Drivers = 0; Componentes = 1; Jogos = 2; Programas = 3; Ferramentas = 4 }
    $items = @($items | Sort-Object { $order[$_.Cat] }, { $_.Group }, { if ($_.Rec) { 0 } else { 1 } }, { $_.Name })
    if ($items.Count -eq 0) { Add-AstraPanelNote $panel $(if ($Script:DlCat -eq 'Drivers' -and $Script:DlStatus -eq 'all') { 'Nenhum driver com download direto para o seu hardware. Veja abaixo o estado dos drivers.' } else { 'Nada encontrado com esse filtro.' }) }
    $last = ''
    foreach ($it in $items) {
        $h = if ($Script:DlCat -eq 'Todos') { "$($it.Cat) · $($it.Group)" } else { $it.Group }
        if ($h -ne $last) { $last = $h; Add-AstraPanelHeader $panel $h }
        [void]$panel.Children.Add((New-AstraDlRow $it))
    }
    if ($Script:DlCat -eq 'Drivers') { Add-AstraDriverReport $panel }
    Update-AstraDlSelection
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

function Update-AstraDlSelection {
    $sel = @($Script:DlSel.Keys | Where-Object { $Script:DlSel[$_] -and $Script:DlMap.ContainsKey($_) })
    $n = $sel.Count
    $Script:UI['DlSelCount'].Text = if ($n -eq 0) { 'Marque o que quer baixar' } elseif ($n -eq 1) { '1 selecionado' } else { "$n selecionados" }
    $Script:UI['BtnDlGo'].IsEnabled = $n -gt 0
}

function Invoke-AstraDlGo {
    $sel = @($Script:DlSel.Keys | Where-Object { $Script:DlSel[$_] -and $Script:DlMap.ContainsKey($_) })
    if ($sel.Count -eq 0) { return }
    foreach ($k in $sel) { [void](Add-AstraDownload -Item $Script:DlMap[$k]); $Script:DlSel[$k] = $false }
    Write-AstraLog "Downloads: $($sel.Count) item(ns) colocados na fila."
    Show-AstraDlList
    Update-AstraDlQueue -Force
}

# ---- Fila ----
function Format-AstraEta {
    param([int]$S)
    if ($S -lt 0) { return '' }
    if ($S -ge 3600) { return '{0}h{1:00}' -f [int][math]::Floor($S / 3600), [int][math]::Floor(($S % 3600) / 60) }
    return '{0}:{1:00}' -f [int][math]::Floor($S / 60), ($S % 60)
}

function New-AstraQueueRow {
    param($It)
    $row = New-Object System.Windows.Controls.Border
    $row.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $row.Background = New-AstraBrush '#17171A'
    $row.Padding = New-AstraThickness 14 9 14 9
    $row.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('1', '280px', 'auto')
    $left = New-Object System.Windows.Controls.StackPanel
    $left.VerticalAlignment = 'Center'
    $name = New-AstraText -Text $It.Name -Size 13 -Bold
    $name.TextTrimming = 'CharacterEllipsis'
    $msg = New-AstraText -Text '' -Size 11 -Color '#8A8A93'
    $msg.TextTrimming = 'CharacterEllipsis'
    $sig = New-AstraText -Text '' -Size 11 -Color '#4ADE80'
    $sig.Visibility = 'Collapsed'
    [void]$left.Children.Add($name); [void]$left.Children.Add($msg); [void]$left.Children.Add($sig)
    [void]$g.Children.Add($left)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.VerticalAlignment = 'Center'
    $mid.Margin = New-AstraThickness 14 0 14 0
    $bar = New-Object System.Windows.Controls.ProgressBar
    $bar.Style = $Script:Window.FindResource('Slim')
    $bar.Value = 0
    $info = New-AstraText -Text '' -Size 11 -Color '#71717A'
    $info.Margin = New-AstraThickness 0 4 0 0
    [void]$mid.Children.Add($bar); [void]$mid.Children.Add($info)
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    [void]$g.Children.Add($mid)
    $btn = New-Object System.Windows.Controls.Button
    $btn.Style = $Script:Window.FindResource('Ghost')
    $btn.Content = 'Cancelar'
    $btn.Padding = New-AstraThickness 12 5 12 5
    $btn.VerticalAlignment = 'Center'
    $btn.Tag = $It
    $btn.Add_Click({ param($s, $e) $s.Tag.Cancel = $true; $s.IsEnabled = $false; $s.Content = 'Cancelando...'; $Script:Sync.DlRev++ })
    [System.Windows.Controls.Grid]::SetColumn($btn, 2)
    [void]$g.Children.Add($btn)
    $row.Child = $g
    Start-AstraFadeIn -El $row -Ms 260 -Dy 8
    return @{ Row = $row; Msg = $msg; Sig = $sig; Bar = $bar; Info = $info; Btn = $btn; Pulse = $false; Last = '' }
}

function Update-AstraDlQueue {
    param([switch]$Force)
    $items = $Script:Sync.DlItems
    if (-not $items) { return }
    $rev = $Script:Sync.DlRev
    if (-not $Force -and $rev -eq $Script:DlSeenRev) { return }
    $Script:DlSeenRev = $rev
    $card = $Script:UI['DlQueueCard']
    $panel = $Script:UI['DlQueuePanel']
    $list = @($items)
    $card.Visibility = if ($list.Count -gt 0) { 'Visible' } else { 'Collapsed' }
    $refreshList = $false
    foreach ($it in $list) {
        $qid = [string]$it.Qid
        if (-not $Script:DlRows.ContainsKey($qid)) { $Script:DlRows[$qid] = New-AstraQueueRow $it; [void]$panel.Children.Add($Script:DlRows[$qid].Row) }
        $r = $Script:DlRows[$qid]
        $st = [string]$it.State
        $r.Msg.Text = [string]$it.Msg
        if ($it.Sig) { $r.Sig.Text = [string][char]0xE73E + '  ' + [string]$it.Sig; $r.Sig.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets, Segoe UI'); $r.Sig.Visibility = 'Visible' }
        $pct = if ($it.Total -gt 0) { [math]::Min(100, 100 * [double]$it.Done / [double]$it.Total) } else { 0 }
        $pulse = $false
        switch ($st) {
            'fila' { $r.Bar.Value = 0; $r.Info.Text = 'Aguardando a vez...' }
            'baixando' {
                $r.Bar.Value = $pct
                $parts = @()
                if ($it.Total -gt 0) { $parts += "$(Format-AstraSize $it.Done) de $(Format-AstraSize $it.Total)" } elseif ($it.Done -gt 0) { $parts += (Format-AstraSize $it.Done) }
                if ($it.Speed -gt 0) { $parts += "$(Format-AstraSize $it.Speed)/s" }
                $eta = Format-AstraEta ([int]$it.Eta)
                if ($eta) { $parts += "faltam $eta" }
                $r.Info.Text = $(if ($parts.Count) { $parts -join '  ·  ' } else { 'Conectando...' })
                if ($it.Total -le 0) { $pulse = $true; $r.Bar.Value = 100 }
            }
            'verificando' { $r.Bar.Value = 100; $r.Info.Text = 'Conferindo a assinatura digital...'; $pulse = $true }
            'instalando' { $r.Bar.Value = 100; $r.Info.Text = 'Instalando...'; $pulse = $true }
            'ok' { $r.Bar.Value = 100; $r.Bar.Foreground = New-AstraBrush '#4ADE80'; $r.Info.Text = 'Concluído' }
            'erro' { $r.Bar.Value = 100; $r.Bar.Foreground = New-AstraBrush '#F87171'; $r.Info.Text = 'Falhou'; $r.Msg.Foreground = New-AstraBrush '#FCA5A5'; $r.Msg.TextWrapping = 'Wrap' }
            'cancelado' { $r.Bar.Value = 0; $r.Info.Text = 'Cancelado' }
        }
        if ($pulse -ne $r.Pulse) { Set-AstraPulse $r.Bar $pulse; $r.Pulse = $pulse }
        $canCancel = $st -in 'fila', 'baixando' -or ($st -eq 'instalando' -and $it.Method -eq 'winget' -and -not $it.Url)
        if ($st -in 'ok', 'erro', 'cancelado') {
            $r.Btn.Visibility = 'Collapsed'
            if ($r.Last -ne $st) {
                if ($st -eq 'ok' -and $Script:DlMap -and $Script:DlMap.ContainsKey($it.Key)) { $Script:DlMap[$it.Key].Status = 'installed'; if ($it.Latest) { $Script:DlMap[$it.Key].Version = $it.Latest }; $refreshList = $true }
                if ($st -eq 'ok' -and $Script:ProgData['update']) { $Script:ProgData['update'] = @($Script:ProgData['update'] | Where-Object { $_.Id -ne $it.Winget }) }
            }
        } else { $r.Btn.Visibility = if ($canCancel -or -not $it.Cancel) { 'Visible' } else { 'Collapsed' }; $r.Btn.IsEnabled = $canCancel -and -not $it.Cancel }
        $r.Last = $st
    }
    $act = @($list | Where-Object { $_.State -in 'baixando', 'verificando', 'instalando' }).Count
    $wait = @($list | Where-Object { $_.State -eq 'fila' }).Count
    $done = @($list | Where-Object { $_.State -eq 'ok' }).Count
    $Script:UI['DlQueueTitle'].Text = "Fila de downloads  ·  $act em andamento, $wait na fila, $done concluído(s)"
    if ($refreshList -and $Script:CurrentPage -eq 'Downloads') { Build-AstraDlFilters; Show-AstraDlList }
    Update-AstraNavBadges
}

function Clear-AstraDlDone {
    if (-not $Script:Sync.DlItems) { return }
    foreach ($it in @($Script:Sync.DlItems)) {
        if ($it.State -in 'ok', 'erro', 'cancelado') {
            $qid = [string]$it.Qid
            if ($Script:DlRows.ContainsKey($qid)) { [void]$Script:UI['DlQueuePanel'].Children.Remove($Script:DlRows[$qid].Row); $Script:DlRows.Remove($qid) }
            $Script:Sync.DlItems.Remove($it)
        }
    }
    Update-AstraDlQueue -Force
}

# ---- Drivers: backup, restauração e relatório ----
function Select-AstraFolder {
    param([string]$Description, [string]$Start = '')
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $Description
    $d.ShowNewFolderButton = $true
    if ($Start -and (Test-Path -LiteralPath $Start)) { $d.SelectedPath = $Start }
    if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $d.SelectedPath }
    return $null
}

function Get-AstraAppFolder {
    if ($Script:AstraScriptPath) { return (Split-Path -Parent $Script:AstraScriptPath) }
    return [Environment]::GetFolderPath('Desktop')
}

$Script:JobDrvBackup = @'
param($Dest)
Backup-AstraDrivers -Dest $Dest
'@
$Script:JobDrvRestore = @'
param($Src)
Restore-AstraDrivers -Source $Src
'@

function Request-AstraDriverBackup {
    $root = Select-AstraFolder -Description 'Onde salvar o backup dos drivers? Prefira um pendrive ou outro disco (não o C:), para não perder ao formatar.' -Start (Get-AstraAppFolder)
    if (-not $root) { return }
    $dest = Join-Path $root ("Drivers-$env:COMPUTERNAME-" + (Get-Date -Format 'yyyyMMdd-HHmm'))
    if ($root -match '^C:' ) { Write-AstraLog 'Backup de drivers no C: some se você formatar. Copie a pasta para um pendrive depois.' 'AVISO' }
    Start-AstraJob -Code $Script:JobDrvBackup -Arguments @(, $dest) -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Backup dos drivers pronto' -Text "$($r['Count']) driver(s) salvos ($(Format-AstraSize $r['Size'])) em $($r['Path']). Depois de formatar, use Restaurar backup e escolha essa pasta." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

function Request-AstraDriverRestore {
    $src = Select-AstraFolder -Description 'Escolha a pasta do backup de drivers (a que começa com Drivers-).' -Start (Get-AstraAppFolder)
    if (-not $src) { return }
    Start-AstraJob -Code $Script:JobDrvRestore -Arguments @(, $src) -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Drivers restaurados' -Text "$($r['Count']) pacote(s) de driver processados. O Windows usa o mais adequado para cada peça. Reinicie o PC para terminar." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

function Add-AstraDriverTools {
    param($Panel)
    $row = New-AstraRow -Tone 'improve'
    $row.Padding = New-AstraThickness 18 14 18 14
    $g = New-AstraGrid @('1', 'auto')
    $tx = New-Object System.Windows.Controls.StackPanel
    $tx.VerticalAlignment = 'Center'
    [void]$tx.Children.Add((New-AstraText -Text 'Backup dos drivers' -Size 14 -Bold))
    [void]$tx.Children.Add((New-AstraText -Text 'Salva uma cópia de todos os drivers instalados. Depois de formatar, restaure tudo de uma vez, sem procurar driver por driver.' -Size 12 -Color '#9AA6C0' -Wrap))
    [void]$g.Children.Add($tx)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 1)
    [void]$bs.Children.Add((New-AstraDlButton 'Restaurar backup' 'Ghost' $null { Request-AstraDriverRestore }))
    [void]$bs.Children.Add((New-AstraDlButton 'Fazer backup' 'Primary' $null { Request-AstraDriverBackup }))
    [void]$bs.Children.Add((New-AstraDlButton 'Gerenciador de Dispositivos' 'Ghost' $null { Start-Process devmgmt.msc }))
    [void]$g.Children.Add($bs)
    $row.Child = $g
    [void]$Panel.Children.Add($row)
}

function Add-AstraDriverReport {
    param($Panel)
    $rep = @($Script:ProgData['drivers']) | Select-Object -First 1
    if ($null -eq $rep) {
        if (-not $Script:Job -and -not $Script:DrvLoading) {
            $Script:DrvLoading = $true
            Start-AstraJob -Code $Script:JobDrivers -OnComplete {
                param($r)
                $Script:DrvLoading = $false
                $Script:ProgData['drivers'] = if ($r) { @($r['Items']) } else { @() }
                if ($Script:CurrentPage -eq 'Downloads' -and $Script:DlCat -eq 'Drivers') { Show-AstraDlList }
            }
        }
        Add-AstraPanelHeader $Panel 'Estado dos drivers'
        Add-AstraPanelNote $Panel 'Lendo dispositivos e drivers...'
        return
    }
    if ($rep['WuOff']) { Add-AstraPanelNote $Panel 'O Windows Update está desligado, então o Windows não atualiza drivers sozinho. Você pode instalar só os drivers que quiser em Programas > Windows Update.' }
    if (@($rep['Problems']).Count -gt 0) {
        Add-AstraPanelHeader $Panel 'Dispositivos com problema'
        foreach ($d in $rep['Problems']) {
            $r = New-AstraRow -Tone 'problem'
            $r.Padding = New-AstraThickness 16 10 16 10
            $g = New-AstraGrid @('1', 'auto')
            $sp = New-Object System.Windows.Controls.StackPanel
            [void]$sp.Children.Add((New-AstraText -Text $d.Name -Size 14 -Bold))
            [void]$sp.Children.Add((New-AstraText -Text ('Problema: ' + $d.Why) -Size 12 -Color '#FACC15' -Wrap))
            [void]$g.Children.Add($sp)
            $b = New-AstraDlButton 'Procurar driver' 'Ghost' $d.Link { param($s, $e) Start-Process $s.Tag }
            [System.Windows.Controls.Grid]::SetColumn($b, 1)
            [void]$g.Children.Add($b)
            $r.Child = $g
            [void]$Panel.Children.Add($r)
        }
    }
    $last = ''
    foreach ($d in @($rep['Main'])) {
        if ($d.Class -ne $last) { $last = $d.Class; Add-AstraPanelHeader $Panel "Instalado agora · $($d.Class)" }
        $r = New-AstraRow
        $r.Padding = New-AstraThickness 16 9 16 9
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-AstraText -Text $d.Name -Size 13 -Bold))
        [void]$sp.Children.Add((New-AstraText -Text "$($d.Provider)  ·  versão $($d.Version)$(if ($d.Date) { "  ·  $($d.Date)" })" -Size 11 -Color '#8A8A93'))
        if ($d.Kind -ne 'SYSTEM' -and $d.Age -gt 365) { [void]$sp.Children.Add((New-AstraText -Text "Driver com $([int]($d.Age / 30)) meses: vale procurar uma versão nova." -Size 11 -Color '#FACC15')) }
        $r.Child = $sp
        [void]$Panel.Children.Add($r)
    }
}

# ---------------- Kit pós-formatação ----------------
$Script:JobKitExport = @'
Get-AstraWingetExport
'@

function Request-AstraKitCreate {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobKitExport -OnComplete {
        param($r)
        $apps = if ($r) { @($r['Items']) } else { @() }
        $items = @()
        $items += @{ Key = '__drivers'; Title = 'Incluir backup dos drivers'; Sub = 'Salva os drivers numa pasta ao lado do kit. Leva alguns minutos e ocupa algumas centenas de MB.'; Group = 'Drivers'; Checked = $true }
        foreach ($a in $apps) { $items += @{ Key = "app:$($a.Id)"; Title = $a.Name; Sub = $(if ($a.Name -ne $a.Id) { $a.Id } else { '' }); Group = 'Programas para reinstalar'; Checked = $true } }
        foreach ($t in @($Script:Tweaks)) {
            if ($Script:LastStatus -and $Script:LastStatus[$t.id]) { $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Group = 'Otimizações ligadas agora'; Checked = ($t.category -ne 'Cuidado'); Danger = ($t.category -eq 'Cuidado') } }
        }
        Show-AstraPick -Title 'Criar kit pós-formatação' -Sub 'Escolha o que vai no kit. Depois de formatar, abra o Astra, clique em Usar kit e tudo é reinstalado e reaplicado de uma vez. Salve o kit num pendrive ou outro disco.' -Items $items -OkText 'Salvar kit' -OnOk {
            param($Sel)
            $dlg = New-Object Microsoft.Win32.SaveFileDialog
            $dlg.Filter = 'Kit do Astra (*.astrakit)|*.astrakit'
            $dlg.FileName = "kit-$env:COMPUTERNAME.astrakit"
            $dlg.InitialDirectory = Get-AstraAppFolder
            if (-not $dlg.ShowDialog()) { return }
            $file = $dlg.FileName
            $appIds = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
            $tw = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
            $drv = ''
            if ($Sel -contains '__drivers') { $drv = ([IO.Path]::GetFileNameWithoutExtension($file) + '-drivers') }
            $kit = [ordered]@{ astraKit = 1; created = (Get-Date).ToString('yyyy-MM-dd HH:mm'); computer = $env:COMPUTERNAME; version = $AstraVersion; apps = $appIds; tweaks = $tw; drivers = $drv }
            ($kit | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $file -Encoding UTF8
            Write-AstraLog "Kit salvo em $file ($($appIds.Count) programas, $($tw.Count) otimizações)." 'OK'
            if ($drv) {
                $Script:KitFile = $file
                Start-AstraJob -Code $Script:JobDrvBackup -Arguments @(, (Join-Path (Split-Path -Parent $file) $drv)) -OnComplete {
                    param($r)
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Kit pronto' -Text "Kit salvo em $($Script:KitFile)$(if ($r) { ", com $($r['Count']) drivers na pasta ao lado" }). Copie o arquivo e a pasta juntos para um pendrive."
                }
            } else { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Kit pronto' -Text "Kit salvo em $file. Copie para um pendrive antes de formatar." }
        }
    }
}

function Request-AstraKitUse {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Kit do Astra (*.astrakit)|*.astrakit'
    $dlg.InitialDirectory = Get-AstraAppFolder
    if (-not $dlg.ShowDialog()) { return }
    try { $kit = Get-Content -LiteralPath $dlg.FileName -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text 'Esse arquivo não é um kit do Astra.'; return }
    if (-not $kit.astraKit) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text 'Esse arquivo não é um kit do Astra.'; return }
    $Script:KitDir = Split-Path -Parent $dlg.FileName
    $items = @()
    if ($kit.drivers) {
        $dp = Join-Path $Script:KitDir $kit.drivers
        $has = Test-Path -LiteralPath $dp
        $items += @{ Key = "drv:$dp"; Title = 'Restaurar drivers do backup'; Sub = $(if ($has) { $dp } else { "Pasta não encontrada: $dp" }); Group = 'Drivers'; Checked = $has }
    }
    $names = @{}
    foreach ($c in (Get-AstraWingetCatalog)) { $names[$c.Id] = $c.Name }
    foreach ($a in @($kit.apps)) { if ($a) { $items += @{ Key = "app:$a"; Title = $(if ($names.ContainsKey($a)) { $names[$a] } else { $a }); Sub = $a; Group = 'Programas (baixados pela fila)'; Checked = $true } } }
    $known = @{}
    foreach ($t in @($Script:Tweaks)) { $known[$t.id] = $t }
    foreach ($id in @($kit.tweaks)) { if ($known.ContainsKey($id)) { $t = $known[$id]; $items += @{ Key = "tw:$id"; Title = $t.name; Group = 'Otimizações'; Checked = ($t.category -ne 'Cuidado'); Danger = ($t.category -eq 'Cuidado') } } }
    Show-AstraPick -Title "Usar kit de $($kit.computer)" -Sub "Criado em $($kit.created). Os programas vão para a fila de downloads, os drivers são restaurados e as otimizações aplicadas (tudo pode ser desfeito em Desfazer mudanças)." -Items $items -OkText 'Começar' -OnOk {
        param($Sel)
        $apps = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
        foreach ($a in $apps) { [void](Add-AstraDownload -Item @{ Key = $a; Name = $(if ($Script:DlMap -and $Script:DlMap.ContainsKey($a)) { $Script:DlMap[$a].Name } else { $a }); Method = 'winget'; Winget = $a; Cat = 'Programas' }) }
        $Script:KitTweaks = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
        $drv = @($Sel | Where-Object { $_ -like 'drv:*' } | ForEach-Object { $_.Substring(4) }) | Select-Object -First 1
        if ($apps.Count) { Show-AstraPage 'Downloads'; Update-AstraDlQueue -Force }
        $applyTweaks = {
            if (@($Script:KitTweaks).Count -gt 0) { Invoke-AstraDialogAction @{ Kind = 'apply'; Ids = $Script:KitTweaks; RestorePoint = $false } }
        }
        if ($drv) {
            $Script:KitApply = $applyTweaks
            Start-AstraJob -Code $Script:JobDrvRestore -Arguments @(, $drv) -OnComplete { param($r); if ($Script:KitApply) { & $Script:KitApply }; $Script:KitApply = $null }
        } else { & $applyTweaks }
    }
}

# ---------------- Windows Update (aba em Programas) ----------------
$Script:JobWuScan = @'
Get-AstraWuUpdates
'@
$Script:JobWuInstall = @'
param($Ids)
Install-AstraWuUpdates -Ids $Ids
'@

function Show-AstraWuList {
    param($Panel)
    $items = $Script:ProgData['wu']
    if ($null -eq $items) { Add-AstraProgNote 'Clique em Procurar atualizações do Windows. O Astra liga o serviço do Windows Update só durante a busca e a instalação, e depois desliga de novo se estava desligado. Nada é instalado sem você escolher.'; return }
    if (@($items).Count -eq 0) { Add-AstraProgNote 'Nenhuma atualização pendente. Seu Windows está em dia.'; return }
    $meta = @{
        seguranca = @('Segurança e cumulativas', 'Recomendado', '#4ADE80', $true)
        defender = @('Antivírus (definições do Defender)', 'Recomendado', '#4ADE80', $true)
        driver = @('Drivers', 'Confira antes', '#FACC15', $false)
        outro = @('Outras', 'Opcional', '#A1A1AA', $false)
        previa = @('Prévias (versões de teste)', 'Não recomendo', '#F87171', $false)
    }
    $last = ''
    foreach ($u in $items) {
        $m = $meta[$u.Kind]
        if ($u.Kind -ne $last) { $last = $u.Kind; Add-AstraProgHeader $m[0] }
        $sub = @()
        if ($u.Kb) { $sub += $u.Kb }
        if ($u.Size -gt 0) { $sub += (Format-AstraSize $u.Size) }
        if ($u.Severity) { $sub += "gravidade: $($u.Severity)" }
        $warn = if ($u.Kind -eq 'driver') { 'Drivers pelo Windows Update às vezes são mais antigos que os do fabricante (principalmente vídeo). Prefira a central de Downloads para a placa de vídeo.' } else { '' }
        [void]$Panel.Children.Add((New-AstraProgRow -Title $u.Title -Sub ($sub -join '  ·  ') -Key $u.Id -Checked ([bool]$m[3]) -Warn $warn -Badges @(, @($m[1], $m[2]))))
    }
}

# ---------------- Ferramentas novas ----------------
function New-AstraToolCard {
    param([string]$Title, [string]$Sub, [int]$Glyph, [object[]]$Buttons = @())
    $card = New-AstraRow
    $card.Padding = New-AstraThickness 18 16 18 16
    $card.Margin = New-AstraThickness 0 0 0 10
    $sp = New-Object System.Windows.Controls.StackPanel
    $g = New-AstraGrid @('auto', '1', 'auto')
    $icon = New-AstraIconTile -Glyph $Glyph -Color '#D4D4D8'
    $icon.VerticalAlignment = 'Center'
    [void]$g.Children.Add($icon)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.Margin = New-AstraThickness 16 0 16 0
    $mid.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    [void]$mid.Children.Add((New-AstraText -Text $Title -Size 14 -Bold))
    $d = New-AstraText -Text $Sub -Size 12 -Color '#8A8A93' -Wrap
    $d.Margin = New-AstraThickness 0 3 0 0
    [void]$mid.Children.Add($d)
    [void]$g.Children.Add($mid)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 2)
    foreach ($b in $Buttons) { [void]$bs.Children.Add($b); $Script:ToolButtons += $b }
    [void]$g.Children.Add($bs)
    [void]$sp.Children.Add($g)
    $body = New-Object System.Windows.Controls.StackPanel
    $body.Margin = New-AstraThickness 58 0 0 0
    [void]$sp.Children.Add($body)
    $card.Child = $sp
    return @{ Card = $card; Body = $body; Buttons = $bs }
}

function New-AstraMiniRow {
    param([string]$Title, [string]$Sub = '', $Badges = @(), $Button = $null, [string]$Warn = '')
    $r = New-Object System.Windows.Controls.Border
    $r.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $r.Background = New-AstraBrush '#17171A'
    $r.Padding = New-AstraThickness 14 9 14 9
    $r.Margin = New-AstraThickness 0 8 0 0
    $g = New-AstraGrid @('1', 'auto')
    $sp = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    [void]$wl.Children.Add((New-AstraText -Text $Title -Size 13 -Bold))
    foreach ($bg in $Badges) { $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]; $bd.Margin = New-AstraThickness 8 1 0 0; [void]$wl.Children.Add($bd) }
    [void]$sp.Children.Add($wl)
    if ($Sub) { [void]$sp.Children.Add((New-AstraText -Text $Sub -Size 11 -Color '#8A8A93' -Wrap)) }
    if ($Warn) { [void]$sp.Children.Add((New-AstraText -Text $Warn -Size 11 -Color '#FACC15' -Wrap)) }
    [void]$g.Children.Add($sp)
    if ($Button) { [System.Windows.Controls.Grid]::SetColumn($Button, 1); [void]$g.Children.Add($Button); $Script:ToolButtons += $Button }
    $r.Child = $g
    Start-AstraFadeIn -El $r -Ms 240 -Dy 6
    return $r
}

# ---- Saúde dos discos ----
$Script:JobDisk = @'
Get-AstraDiskHealth
'@
$Script:JobTrim = @'
Enable-AstraTrim
Get-AstraDiskHealth
'@

function Show-AstraDiskResult {
    param($R)
    $body = $Script:DiskCard.Body
    $body.Children.Clear()
    if (-not $R) { return }
    foreach ($d in @($R['Disks'])) {
        $lv = switch ($d.Level) { 'ok' { @('Saúde boa', '#4ADE80') } 'atencao' { @('Atenção', '#FACC15') } default { @('Problema', '#F87171') } }
        $badges = @(, $lv)
        if ($null -ne $d.Temp) { $badges += , @("$($d.Temp) °C", $(if ($d.Temp -ge 60) { '#FACC15' } else { '#A1A1AA' })) }
        if ($null -ne $d.Wear) { $badges += , @("Desgaste $($d.Wear)%", $(if ($d.Wear -ge 80) { '#FACC15' } else { '#A1A1AA' })) }
        if ($d.Hours) { $badges += , @("$('{0:N0}' -f $d.Hours) h ligado", '#A1A1AA') }
        $sub = "$($d.Media)  ·  $($d.SizeGb) GB  ·  $($d.Bus)$(if ($d.Drives) { "  ·  unidades $($d.Drives)" })"
        $warn = if (@($d.Issues).Count) { 'Atenção: ' + (@($d.Issues) -join '; ') + '. Faça backup dos seus arquivos importantes.' } else { '' }
        [void]$body.Children.Add((New-AstraMiniRow -Title $d.Name -Sub $sub -Badges $badges -Warn $warn))
    }
    $hasSsd = @($R['Disks'] | Where-Object { $_.Media -match 'SSD' }).Count -gt 0
    if ($hasSsd -and $R['Trim'] -eq $false) {
        $b = New-AstraDlButton 'Ativar TRIM' 'Primary' $null { Start-AstraJob -Code $Script:JobTrim -OnComplete { param($r) Show-AstraDiskResult $r } }
        [void]$body.Children.Add((New-AstraMiniRow -Title 'TRIM desligado' -Sub 'O TRIM mantém o SSD rápido com o tempo. O Windows deveria deixar ligado.' -Badges @(, @('Recomendado ligar', '#FACC15')) -Button $b))
    } elseif ($hasSsd -and $R['Trim']) {
        [void]$body.Children.Add((New-AstraMiniRow -Title 'TRIM ligado' -Sub 'O Windows avisa o SSD sobre espaço livre, o que mantém a velocidade.' -Badges @(, @('OK', '#4ADE80'))))
    }
    if (@($R['Disks']).Count -gt 0 -and @($R['Disks'] | Where-Object { $null -eq $_.Temp -and $null -eq $_.Wear }).Count -gt 0) {
        [void]$body.Children.Add((New-AstraText -Text 'Alguns discos não informam temperatura e desgaste ao Windows. Para o SMART completo, use o CrystalDiskInfo (em Baixar programas > Ferramentas).' -Size 11 -Color '#55555C' -Wrap))
    }
}

# ---- DNS ----
$Script:JobDnsTest = @'
Invoke-AstraDnsBenchmark
'@
$Script:JobDnsSet = @'
param($Servers)
Set-AstraDns -Servers $Servers
Invoke-AstraDnsBenchmark
'@
$Script:JobDnsRestore = @'
[void](Restore-AstraDns)
Invoke-AstraDnsBenchmark
'@

function Show-AstraDnsResult {
    param($R)
    $body = $Script:DnsCard.Body
    $body.Children.Clear()
    if (-not $R) { return }
    $items = @($R['Items'])
    $best = $items | Where-Object { $null -ne $_.Ms } | Select-Object -First 1
    $cur = $items | Where-Object { $_.Current } | Select-Object -First 1
    if ($best -and $cur -and $null -ne $cur.Ms -and -not $best.Current) {
        $gain = [int]$cur.Ms - [int]$best.Ms
        $txt = if ($gain -ge 5) { "O $($best.Name) respondeu $gain ms mais rápido que o seu DNS atual." } else { 'A diferença é pequena: trocar de DNS não muda quase nada aqui.' }
        [void]$body.Children.Add((New-AstraText -Text $txt -Size 12 -Color '#9AA6C0' -Wrap))
    }
    $rank = 0
    foreach ($it in $items) {
        $rank++
        $badges = @()
        if ($null -ne $it.Ms) { $badges += , @("$($it.Ms) ms", $(if ($rank -eq 1) { '#4ADE80' } else { '#A1A1AA' })) } else { $badges += , @('sem resposta', '#F87171') }
        if ($it.Current) { $badges += , @('em uso', '#93C5FD') }
        if ($rank -eq 1 -and $null -ne $it.Ms) { $badges += , @('mais rápido', '#4ADE80') }
        $b = $null
        if (-not $it.Current -and $it.Key -ne 'atual' -and $null -ne $it.Ms) {
            $b = New-AstraDlButton 'Usar este' $(if ($rank -eq 1) { 'Primary' } else { 'Ghost' }) $it {
                param($s, $e)
                $p = $s.Tag
                Show-AstraDialog -Title "Usar o DNS $($p.Name)?" -OkText 'Trocar' -Glyph 0xE774 -Text "O DNS da sua conexão passa a ser $($p.Servers -join ' e '). O DNS anterior fica salvo e você volta a ele com 1 clique aqui mesmo." -Action @{ Kind = 'dnsset'; Servers = $p.Servers }
            }
        }
        $sub = if ($it.Servers) { @($it.Servers) -join ', ' } else { '' }
        [void]$body.Children.Add((New-AstraMiniRow -Title $it.Name -Sub $sub -Badges $badges -Button $b))
    }
    Update-AstraDnsRestoreButton
}

function Update-AstraDnsRestoreButton {
    if ($Script:DnsRestoreBtn) { $Script:DnsRestoreBtn.Visibility = if (Test-Path -LiteralPath (Get-AstraDnsBackupPath)) { 'Visible' } else { 'Collapsed' } }
}

# ---- Duplicados ----
$Script:JobDup = @'
param($Root)
Find-AstraDuplicates -Root $Root
'@
$Script:JobDupRemove = @'
param($Paths)
Remove-AstraDuplicates -Paths $Paths
'@

function Request-AstraDuplicates {
    $root = Select-AstraFolder -Description 'Em qual pasta procurar arquivos duplicados? (ex.: Downloads, Documentos ou um disco inteiro)' -Start ([Environment]::GetFolderPath('UserProfile'))
    if (-not $root) { return }
    Start-AstraJob -Code $Script:JobDup -Arguments @(, $root) -OnComplete {
        param($r)
        if (-not $r -or @($r['Groups']).Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nenhum duplicado' -Text "Não encontrei arquivos repetidos (de 1 MB ou mais) nessa pasta$(if ($r) { ". Arquivos verificados: $($r['Scanned'])" })."; return }
        $groups = @($r['Groups'] | Select-Object -First 200)
        $items = @()
        $Script:DupGroups = @{}
        $gi = 0
        foreach ($g in $groups) {
            $gi++
            $label = "Grupo $gi  ·  $(@($g.Files).Count) cópias de $(Format-AstraSize $g.Size)"
            $first = $true
            foreach ($f in @($g.Files)) {
                $Script:DupGroups[$f.Path] = $gi
                $items += @{ Key = $f.Path; Title = $f.Path; Sub = $(if ($first) { "Mais antigo ($($f.Date)): fica guardado" } else { "Cópia de $($f.Date): vai para a Lixeira" }); Group = $label; Checked = -not $first }
                $first = $false
            }
        }
        Show-AstraPick -Title "Duplicados: $(Format-AstraSize $r['Waste']) para liberar" -Sub 'Marcados vão para a Lixeira. Em cada grupo pelo menos 1 arquivo é sempre mantido, mesmo que você marque todos.' -Items $items -OkText 'Mandar para a Lixeira' -Danger -OnOk {
            param($Sel)
            # nunca apaga todas as cópias de um grupo
            $byGroup = @{}
            foreach ($p in $Script:DupGroups.Keys) { $g = $Script:DupGroups[$p]; if (-not $byGroup.ContainsKey($g)) { $byGroup[$g] = @() }; $byGroup[$g] += $p }
            $sel = @($Sel)
            foreach ($g in $byGroup.Keys) {
                $all = $byGroup[$g]
                if (@($all | Where-Object { $sel -contains $_ }).Count -eq $all.Count) { $sel = @($sel | Where-Object { $_ -ne $all[0] }) }
            }
            if ($sel.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobDupRemove -Arguments @(, [string[]]$sel) -OnComplete {
                param($x)
                if ($x) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Pronto' -Text "$($x['Ok']) arquivo(s) foram para a Lixeira ($(Format-AstraSize $x['Bytes'])). Esvazie a Lixeira para liberar o espaço de verdade." }
            }
        }
    }
}

# ---- Manutenção agendada ----
$Script:JobMaintSet = @'
param($Enabled, $Day, $Hour, $Path)
Set-AstraMaintSchedule -Enabled $Enabled -Day $Day -Hour $Hour -ScriptPath $Path
Get-AstraMaintConfig
'@

function Get-AstraDayNames { return [ordered]@{ Sunday = 'Dom'; Monday = 'Seg'; Tuesday = 'Ter'; Wednesday = 'Qua'; Thursday = 'Qui'; Friday = 'Sex'; Saturday = 'Sáb' } }

function Show-AstraMaint {
    $c = $Script:MaintCfg
    $body = $Script:MaintCard.Body
    $body.Children.Clear()
    $days = Get-AstraDayNames
    $full = @{ Sunday = 'domingo'; Monday = 'segunda'; Tuesday = 'terça'; Wednesday = 'quarta'; Thursday = 'quinta'; Friday = 'sexta'; Saturday = 'sábado' }
    $st = if ($c.Enabled) { "Ligada: toda $($full[[string]$c.Day]) às $($c.Hour)h." } else { 'Desligada.' }
    if ($c.LastRun) { $st += "  Última limpeza: $($c.LastRun), $(Format-AstraSize ([double]$c.LastFreed)) liberados." }
    $t = New-AstraText -Text $st -Size 12 -Color $(if ($c.Enabled) { '#4ADE80' } else { '#8A8A93' }) -Wrap
    $t.Margin = New-AstraThickness 0 10 0 6
    [void]$body.Children.Add($t)
    $wd = New-Object System.Windows.Controls.WrapPanel
    [void]$wd.Children.Add((New-AstraText -Text 'Dia ' -Size 12 -Color '#8A8A93'))
    foreach ($k in $days.Keys) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $Script:Window.FindResource($(if ([string]$Script:MaintPick.Day -eq $k) { 'ChipOn' } else { 'Chip' }))
        $b.Content = $days[$k]; $b.Tag = $k; $b.Padding = New-AstraThickness 10 4 10 4; $b.Margin = New-AstraThickness 6 0 0 6
        $b.Add_Click({ param($s, $e) $Script:MaintPick.Day = [string]$s.Tag; Show-AstraMaint })
        [void]$wd.Children.Add($b)
    }
    [void]$body.Children.Add($wd)
    $wh = New-Object System.Windows.Controls.WrapPanel
    [void]$wh.Children.Add((New-AstraText -Text 'Hora' -Size 12 -Color '#8A8A93'))
    foreach ($h in 8, 10, 12, 14, 18, 20, 22) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $Script:Window.FindResource($(if ([int]$Script:MaintPick.Hour -eq $h) { 'ChipOn' } else { 'Chip' }))
        $b.Content = "$($h)h"; $b.Tag = $h; $b.Padding = New-AstraThickness 10 4 10 4; $b.Margin = New-AstraThickness 6 0 0 6
        $b.Add_Click({ param($s, $e) $Script:MaintPick.Hour = [int]$s.Tag; Show-AstraMaint })
        [void]$wh.Children.Add($b)
    }
    [void]$body.Children.Add($wh)
    $names = @((Get-AstraCleanupTargets | Where-Object { @($c.Items) -contains $_.Id }) | ForEach-Object { $_.Name })
    $n = New-AstraText -Text ("O que é limpo: " + ($names -join ', ') + '. Roda escondido, sem abrir janela. O PC precisa estar ligado e com você conectado no horário (se estiver desligado, roda assim que ligar).') -Size 11 -Color '#55555C' -Wrap
    $n.Margin = New-AstraThickness 0 4 0 0
    [void]$body.Children.Add($n)
    $Script:MaintBtnOn.Content = if ($c.Enabled) { 'Salvar horário' } else { 'Ligar' }
    $Script:MaintBtnOff.Visibility = if ($c.Enabled) { 'Visible' } else { 'Collapsed' }
}

function Set-AstraMaint {
    param([bool]$On)
    Start-AstraJob -Code $Script:JobMaintSet -Arguments @($On, [string]$Script:MaintPick.Day, [int]$Script:MaintPick.Hour, [string]$Script:AstraScriptPath) -OnComplete {
        param($r)
        if ($r) { $Script:MaintCfg = $r; Show-AstraMaint }
    }
}

$Script:JobNetFix = @'
Repair-AstraInternet
'@

function Build-AstraToolsV10 {
    $panel = $Script:UI['ToolsPanel']
    $pos = 1
    # Reparo de internet com 1 clique
    $bNet = New-AstraDlButton 'Consertar agora' 'Primary' $null {
        Start-AstraJob -Code $Script:JobNetFix -OnComplete { param($r) Show-AstraDialog -Info -Glyph 0xE968 -OkText 'OK' -Title 'Reparo de internet' -Text $(if ($r) { [string]$r } else { 'Veja os detalhes em Atividade.' }) }
    }
    $net = New-AstraToolCard -Title 'Consertar a internet (1 clique)' -Sub 'Testa a conexão, limpa o DNS, remove proxy esquecido, renova o IP e reinicia a placa de rede. Testa de novo e diz se resolveu. Não precisa reiniciar o PC. A internet cai por alguns segundos.' -Glyph 0xE968 -Buttons @($bNet)
    $panel.Children.Insert($pos, $net.Card); $pos++
    # DNS
    $bDns = New-AstraDlButton 'Testar DNS' 'Primary' $null { Start-AstraJob -Code $Script:JobDnsTest -OnComplete { param($r) Show-AstraDnsResult $r } }
    $bDnsBack = New-AstraDlButton 'Voltar ao DNS anterior' 'Ghost' $null { Start-AstraJob -Code $Script:JobDnsRestore -OnComplete { param($r) Show-AstraDnsResult $r } }
    $Script:DnsRestoreBtn = $bDnsBack
    $Script:DnsCard = New-AstraToolCard -Title 'Teste de DNS' -Sub 'Mede Cloudflare, Google, Quad9, OpenDNS e AdGuard na sua internet e mostra qual responde mais rápido. Você escolhe se quer trocar, e pode voltar quando quiser.' -Glyph 0xE774 -Buttons @($bDnsBack, $bDns)
    $panel.Children.Insert($pos, $Script:DnsCard.Card); $pos++
    Update-AstraDnsRestoreButton
    # Saúde dos discos
    $bDisk = New-AstraDlButton 'Verificar discos' 'Primary' $null { Start-AstraJob -Code $Script:JobDisk -OnComplete { param($r) Show-AstraDiskResult $r } }
    $Script:DiskCard = New-AstraToolCard -Title 'Saúde dos discos' -Sub 'Estado do SSD/HD pelo SMART: saúde, temperatura, desgaste, horas ligado e erros de leitura. Também confere se o TRIM está ligado.' -Glyph 0xEDA2 -Buttons @($bDisk)
    $panel.Children.Insert($pos, $Script:DiskCard.Card); $pos++
    # Duplicados
    $bDup = New-AstraDlButton 'Escolher pasta' 'Primary' $null { Request-AstraDuplicates }
    $dup = New-AstraToolCard -Title 'Arquivos duplicados' -Sub 'Encontra arquivos com conteúdo idêntico (não só o mesmo nome) e manda as cópias para a Lixeira. Pastas do Windows e de programas são ignoradas.' -Glyph 0xE8C8 -Buttons @($bDup)
    $panel.Children.Insert($pos, $dup.Card); $pos++
    # Manutenção agendada
    $Script:MaintBtnOff = New-AstraDlButton 'Desligar' 'Ghost' $null { Set-AstraMaint $false }
    $Script:MaintBtnOn = New-AstraDlButton 'Ligar' 'Primary' $null { Set-AstraMaint $true }
    $Script:MaintCard = New-AstraToolCard -Title 'Manutenção agendada' -Sub 'Limpeza automática toda semana, no dia e horário que você escolher.' -Glyph 0xE823 -Buttons @($Script:MaintBtnOff, $Script:MaintBtnOn)
    $panel.Children.Insert($pos, $Script:MaintCard.Card); $pos++
    $Script:MaintCfg = Get-AstraMaintConfig
    $Script:MaintPick = @{ Day = [string]$Script:MaintCfg.Day; Hour = [int]$Script:MaintCfg.Hour }
    Show-AstraMaint
}

# ---------------- Inicialização das telas novas ----------------
function Initialize-AstraV10 {
    $Script:DlCat = 'Todos'
    $Script:DlStatus = 'all'
    $Script:DlSel = @{}
    $Script:DlMap = @{}
    $Script:DlData = $null
    $Script:DlRows = @{}
    $Script:DlSeenRev = -1
    $Script:DlLoading = $false
    $Script:DrvLoading = $false
    Build-AstraDlFilters
    Build-AstraToolsV10
    $Script:UI['NavDownloads'].Add_Checked({ Show-AstraPage 'Downloads' })
    $Script:UI['BtnDlGo'].Add_Click({ Invoke-AstraDlGo })
    $Script:UI['BtnDlRefresh'].Add_Click({ Start-AstraDlScan })
    $Script:UI['BtnDlClear'].Add_Click({ Clear-AstraDlDone })
    $Script:UI['BtnKitCreate'].Add_Click({ Request-AstraKitCreate })
    $Script:UI['BtnKitUse'].Add_Click({ Request-AstraKitUse })
    $Script:UI['BtnDlRec'].Add_Click({
        if (-not $Script:DlData) { return }
        foreach ($it in $Script:DlData) { if ($it.Rec -and $it.Status -ne 'installed' -and $it.Method -ne 'link') { $Script:DlSel[$it.Key] = $true } }
        Show-AstraDlList
    })
    $Script:UI['DlSearch'].Add_TextChanged({
        $Script:UI['DlSearchHint'].Visibility = if ($Script:UI['DlSearch'].Text) { 'Collapsed' } else { 'Visible' }
        Show-AstraDlList
    })
    Update-AstraDlSelection
}

function Invoke-AstraV10Tick {
    if ($Script:Sync.DlItems) { Update-AstraDlQueue }
    if ($Script:BadgeJob) { Receive-AstraBadgeScan }
}
# ===== src\ui\GuiV11.ps1 =====
# Astra Cleaner Optimizations - telas da v1.1: Em uso agora, tempo de boot, RAM em espera, etiquetas, relatório e Modo Gamer Extremo

# ---------------- Em uso agora ----------------
function Get-AstraProcSorts { return @(@{ Key = 'Cpu'; Label = 'Mais CPU' }, @{ Key = 'Ram'; Label = 'Mais RAM' }, @{ Key = 'Io'; Label = 'Mais disco/rede' }) }

function Build-AstraProcChips {
    $wp = $Script:UI['ProcSortChips']
    $wp.Children.Clear()
    foreach ($s in (Get-AstraProcSorts)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = $s.Label; $b.Tag = $s.Key
        $b.Style = $Script:Window.FindResource($(if ($Script:ProcSort -eq $s.Key) { 'ChipOn' } else { 'Chip' }))
        $b.Add_Click({ param($x, $e) $Script:ProcSort = [string]$x.Tag; Build-AstraProcChips; $Script:ProcSeen = $null; Update-AstraProcView })
        [void]$wp.Children.Add($b)
    }
}

function New-AstraProcRow {
    $row = New-AstraRow
    $row.Padding = New-AstraThickness 16 8 8 8
    $row.Margin = New-AstraThickness 0 0 0 5
    $g = New-AstraGrid @('1', '90px', '100px', '110px', '96px')
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    $name = New-AstraText -Text '' -Size 13 -Bold
    $name.TextTrimming = 'CharacterEllipsis'
    $desc = New-AstraText -Text '' -Size 11 -Color '#71717A'
    $desc.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($name); [void]$sp.Children.Add($desc)
    [void]$g.Children.Add($sp)
    $cells = @()
    for ($c = 1; $c -le 3; $c++) {
        $t = New-AstraText -Text '' -Size 13 -Color '#D4D4D8'
        $t.HorizontalAlignment = 'Right'; $t.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($t, $c)
        [void]$g.Children.Add($t)
        $cells += $t
    }
    $btn = New-Object System.Windows.Controls.Button
    $btn.Style = $Script:Window.FindResource('Ghost')
    $btn.Content = 'Fechar'
    $btn.Padding = New-AstraThickness 12 5 12 5
    $btn.HorizontalAlignment = 'Right'; $btn.VerticalAlignment = 'Center'
    $btn.Add_Click({
        param($s, $e)
        $p = $s.Tag
        if (-not $p) { return }
        $n = if ($p.Desc) { "$($p.Desc) ($($p.Name))" } else { $p.Name }
        Show-AstraDialog -Title "Fechar $n?" -OkText 'Fechar' -Glyph 0xE711 -Text "Fecha $($p.Count) processo(s) na hora. Trabalho não salvo nesse programa será perdido. Se ele abrir sozinho de novo, desligue-o em Inicialização." -Action @{ Kind = 'custom'; Pids = @($p.Pids); Name = $n; Run = { param($a) [void](Stop-AstraProcessGroup -Pids $a.Pids -Name $a.Name); $Script:ProcSeen = $null } }
    })
    [System.Windows.Controls.Grid]::SetColumn($btn, 4)
    [void]$g.Children.Add($btn)
    $row.Child = $g
    return @{ Row = $row; Name = $name; Desc = $desc; Cpu = $cells[0]; Ram = $cells[1]; Io = $cells[2]; Btn = $btn }
}

function Update-AstraProcView {
    if ($Script:CurrentPage -ne 'Monitor') { return }
    $d = $Script:Sync.Procs
    if (-not $d) { return }
    if ($Script:ProcSeen -eq $d.At) { return }
    $Script:ProcSeen = $d.At
    if ($d.Error) { $Script:UI['ProcSummary'].Text = "Não consegui ler os processos: $($d.Error)"; return }
    $hide = [bool]$Script:UI['ChkProcHideSys'].IsChecked
    $all = @($d.List)
    $list = @($all | Where-Object { -not ($hide -and $_.System) } | Sort-Object { $_[$Script:ProcSort] } -Descending | Select-Object -First 30)
    $cpu = 0.0; foreach ($p in $all) { $cpu += $p.Cpu }
    $sum = "CPU total $([math]::Min(100, [math]::Round($cpu)))%  ·  $($d.Total) processos"
    if ($d.TotalMem -gt 0) { $sum += "  ·  RAM $('{0:N1}' -f (($d.TotalMem - $d.FreeMem) / 1GB)) de $('{0:N1}' -f ($d.TotalMem / 1GB)) GB em uso" }
    if ($d.Standby -gt 0) { $sum += "  ·  $(Format-AstraSize $d.Standby) em espera (cache)" }
    $Script:UI['ProcSummary'].Text = $sum + '. Disco/rede soma leitura e gravação em disco e rede de cada programa.'
    $panel = $Script:UI['ProcPanel']
    while ($Script:ProcRows.Count -lt $list.Count) { $r = New-AstraProcRow; $Script:ProcRows += $r; [void]$panel.Children.Add($r.Row) }
    for ($i = 0; $i -lt $Script:ProcRows.Count; $i++) {
        $r = $Script:ProcRows[$i]
        if ($i -ge $list.Count) { $r.Row.Visibility = 'Collapsed'; continue }
        $p = $list[$i]
        $r.Row.Visibility = 'Visible'
        $r.Name.Text = $(if ($p.Count -gt 1) { "$($p.Name)  ($($p.Count))" } else { $p.Name })
        $r.Desc.Text = $(if ($p.Desc) { $p.Desc } elseif ($p.Path) { $p.Path } else { $(if ($p.System) { 'Processo do Windows' } else { '' }) })
        $r.Desc.ToolTip = $(if ($p.Path) { $p.Path } else { $null })
        $r.Cpu.Text = '{0:N1}%' -f $p.Cpu
        $r.Cpu.Foreground = New-AstraBrush $(if ($p.Cpu -ge 25) { '#FACC15' } elseif ($p.Cpu -ge 5) { '#ECECEE' } else { '#8A8A93' })
        $r.Ram.Text = Format-AstraSize $p.Ram
        $r.Ram.Foreground = New-AstraBrush $(if ($p.Ram -ge 1GB) { '#FACC15' } else { '#D4D4D8' })
        $r.Io.Text = $(if ($p.Io -gt 0) { "$(Format-AstraSize $p.Io)/s" } else { '—' })
        $r.Btn.Tag = $p
        $r.Btn.Visibility = if ($p.System) { 'Hidden' } else { 'Visible' }
    }
}

$Script:JobPurgeRam = @'
Clear-AstraStandbyMemory
'@

function Request-AstraPurgeRam {
    Start-AstraJob -Code $Script:JobPurgeRam -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'RAM em espera liberada' -Text "$(Format-AstraSize $r['Freed']) de cache foram devolvidos como memória livre. Isso ajuda jogos que travam por falta de RAM livre; o Windows volta a encher o cache aos poucos, o que é normal." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

# ---------------- Tempo de boot por programa ----------------
function Get-AstraBootImpactFor {
    param($It)
    $bi = $Script:BootImpact
    if (-not $bi -or -not $bi['Map']) { return $null }
    $m = $bi['Map']
    $keys = @()
    if ($It.Path) { $keys += ([IO.Path]::GetFileName([string]$It.Path)).ToLowerInvariant() }
    if ($It.ServiceName) { $keys += ([string]$It.ServiceName).ToLowerInvariant() }
    foreach ($k in $keys) { if ($k -and $m.ContainsKey($k)) { return $m[$k] } }
    return $null
}

# ---------------- Etiquetas de cada otimização ----------------
# Desempenho 0-3; Segurança -2..+1; Estabilidade -1..+1
function Get-AstraTweakAxes {
    param([string]$Id)
    $perf = @{ 'power-ultimate' = 2; 'background-apps' = 2; 'startup-delay' = 1; 'sysmain-manual' = 1; 'search-indexing-manual' = 1; 'services-manual' = 1; 'game-dvr' = 2; 'game-priority' = 1; 'hags' = 1; 'telemetry' = 1; 'bing-search' = 1; 'copilot-off' = 1; 'recall-off' = 2; 'widgets-off' = 1; 'transparency-off' = 1; 'menu-delay' = 1; 'classic-context-menu' = 1; 'delivery-optimization' = 1; 'network-throttling' = 1; 'game-mode' = 1; 'windowed-optimizations' = 1; 'power-throttling-off' = 1; 'edge-background' = 1; 'vbs-off' = 3; 'ntfs-last-access' = 1; 'phone-link-off' = 1; 'fast-shutdown' = 1; 'min-animate-off' = 1; 'cortana-off' = 1; 'defender-off' = 2; 'spectre-off' = 2; 'wu-auto-off' = 1 }
    $sec = @{ 'vbs-off' = -1; 'defender-off' = -2; 'firewall-off' = -2; 'smartscreen-off' = -2; 'uac-silent' = -2; 'spectre-off' = -2; 'wu-auto-off' = -2; 'file-extensions' = 1; 'autoplay-off' = 1 }
    $stab = @{ 'hags' = -1; 'windowed-optimizations' = -1; 'reserved-storage-off' = -1; 'wu-auto-off' = -1; 'fast-startup-off' = 1; 'services-manual' = 0 }
    return @{ Perf = $(if ($perf.ContainsKey($Id)) { $perf[$Id] } else { 0 }); Sec = $(if ($sec.ContainsKey($Id)) { $sec[$Id] } else { 0 }); Stab = $(if ($stab.ContainsKey($Id)) { $stab[$Id] } else { 0 }) }
}

function New-AstraTweakAxisPanel {
    param([string]$Id)
    $a = Get-AstraTweakAxes $Id
    $wp = New-Object System.Windows.Controls.WrapPanel
    # Mostra só os selos que mudam algo: menos poluição visual nos cards.
    $badges = @()
    if ($a.Perf -ne 0) {
        $p = switch ($a.Perf) { 3 { @('Desempenho: ganho alto', '#4ADE80') } 2 { @('Desempenho: ganho médio', '#4ADE80') } default { @('Desempenho: ganho pequeno', '#A3E635') } }
        $badges += , @($p[0], $p[1], 'Quanto essa opção costuma deixar o PC mais rápido ou leve.')
    }
    if ($a.Sec -ne 0) {
        $s = switch ($a.Sec) { -2 { @('Segurança: reduz muito', '#FB923C') } -1 { @('Segurança: reduz', '#FBBF24') } 1 { @('Segurança: melhora', '#4ADE80') } }
        $badges += , @($s[0], $s[1], 'Se a opção deixa o PC mais exposto a vírus e ataques.')
    }
    if ($a.Stab -ne 0) {
        $e = switch ($a.Stab) { -1 { @('Estabilidade: pode dar problema em alguns PCs', '#FACC15') } 1 { @('Estabilidade: melhora', '#4ADE80') } }
        $badges += , @($e[0], $e[1], 'Se a opção pode causar travamentos, erros ou incompatibilidades.')
    }
    $wp.Margin = if ($badges.Count) { New-AstraThickness 0 6 0 0 } else { New-AstraThickness 0 0 0 0 }
    foreach ($x in $badges) {
        $b = New-AstraBadge -Text $x[0] -Hex $x[1]
        $b.ToolTip = $x[2]
        [void]$wp.Children.Add($b)
    }
    return $wp
}

# ---------------- Relatório do PC ----------------
$Script:JobReport = @'
param($Findings, $Temps)
New-AstraPcReport -Findings $Findings -Temps $Temps
'@

function Request-AstraReport {
    $temps = $null
    if ($Script:Sync.Temps) { $temps = @{ Cpu = $Script:Sync.Temps.Cpu; Gpu = $Script:Sync.Temps.Gpu; GpuLoad = $Script:Sync.Temps.GpuLoad } }
    Start-AstraJob -Code $Script:JobReport -Arguments @([object[]]@($Script:LastFindings), $temps) -OnComplete {
        param($r)
        if (-not $r) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.'; return }
        try { [System.Windows.Clipboard]::SetText([string]$r['Text']) } catch { }
        try { Start-Process ([string]$r['File']) } catch { }
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Relatório pronto' -Text "Salvei na Área de Trabalho e abri no navegador: $($r['File']). A versão em texto já está copiada: é só colar (Ctrl+V) no fórum ou no Discord."
    }
}

# ---------------- Modo Gamer Extremo ----------------
$Script:JobExtPrep = @'
@{ Bloat = @(Get-AstraBloatInstalled); OneDrive = (@(Get-AstraExtremeOneDrive).Count -gt 0); Edge = (Get-AstraEdgeInfo).Installed }
'@
$Script:JobExtreme = @'
param($Ids, $Pkgs, $OneDrive, $Edge, $EdgeWv)
Invoke-AstraExtreme -TweakIds $Ids -Pkgs $Pkgs -OneDrive $OneDrive -Edge $Edge -EdgeWebView $EdgeWv
'@

function Build-AstraExtremeCard {
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush '#140C1E'
    $card.BorderBrush = New-AstraBrush '#4C1D95'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 18 20 18
    $card.Margin = New-AstraThickness 0 0 0 14
    $sp = New-Object System.Windows.Controls.StackPanel
    $hd = New-Object System.Windows.Controls.DockPanel
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($bs, 'Right')
    $undo = New-Object System.Windows.Controls.Button
    $undo.Style = $Script:Window.FindResource('Ghost'); $undo.Content = 'Desfazer Modo Extremo'; $undo.Margin = New-AstraThickness 8 0 0 0
    $undo.Add_Click({
        $ids = @((Get-AstraState).applied | Where-Object { $_.id -like 'ext-*' } | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) { return }
        Show-AstraDialog -Title 'Desfazer o Modo Gamer Extremo?' -OkText 'Desfazer' -Glyph 0xE7A7 -Text "Os $($ids.Count) grupos de serviços, tarefas e efeitos voltam exatamente como estavam antes. Apps removidos não voltam sozinhos: reinstale pela Microsoft Store se precisar. As otimizações normais continuam (desfaça em Desfazer mudanças se quiser)." -Action @{ Kind = 'undo'; Ids = $ids }
    })
    $go = New-Object System.Windows.Controls.Button
    $go.Style = $Script:Window.FindResource('Danger'); $go.Content = 'Ver e escolher'; $go.Margin = New-AstraThickness 8 0 0 0
    $go.Add_Click({ Request-AstraExtreme })
    [void]$bs.Children.Add($undo); [void]$bs.Children.Add($go)
    $Script:ExtUndoBtn = $undo
    $Script:ToolButtons += $go
    [void]$hd.Children.Add($bs)
    $tx = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    [void]$wl.Children.Add((New-AstraText -Text 'Modo Gamer Extremo' -Size 17 -Bold -Color '#E9D5FF'))
    $bd = New-AstraBadge -Text 'Windows no mínimo' -Hex '#C4B5FD'
    $bd.Margin = New-AstraThickness 10 2 0 0
    [void]$wl.Children.Add($bd)
    [void]$tx.Children.Add($wl)
    $d = New-AstraText -Text 'Deixa o Windows só com o necessário para jogar: desliga dezenas de serviços e tarefas de fundo, efeitos visuais e telemetria, aplica todas as otimizações de jogos e remove os apps que vêm com o Windows. Antes você vê a lista completa e o que cada item faz parar de funcionar. Cria um ponto de restauração obrigatório e tudo (menos os apps removidos) pode ser desfeito com 1 clique.' -Size 12 -Color '#C4B5D8' -Wrap
    $d.Margin = New-AstraThickness 0 6 16 0
    [void]$tx.Children.Add($d)
    $st = New-AstraText -Text '' -Size 12 -Bold -Color '#A78BFA'
    $st.Margin = New-AstraThickness 0 8 0 0
    $Script:ExtStatus = $st
    [void]$tx.Children.Add($st)
    [void]$hd.Children.Add($tx)
    [void]$sp.Children.Add($hd)
    $card.Child = $sp
    return $card
}

function Update-AstraExtremeCard {
    if (-not $Script:ExtStatus) { return }
    $applied = @((Get-AstraState).applied | Where-Object { $_.id -like 'ext-*' }).Count
    $total = @($Script:ExtremeTweaks).Count
    $Script:ExtStatus.Text = if ($applied -gt 0) { "Ativo: $applied de $total grupos aplicados." } else { 'Desligado.' }
    $Script:ExtUndoBtn.Visibility = if ($applied -gt 0) { 'Visible' } else { 'Collapsed' }
}

function Request-AstraExtreme {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobExtPrep -OnComplete {
        param($r)
        $items = @()
        foreach ($t in @($Script:ExtremeTweaks)) {
            $on = $Script:LastStatus -and $Script:LastStatus[$t.id]
            $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Sub = "$($t.description) Para de funcionar: $($t.breaks)"; Group = '1. Serviços, tarefas e efeitos do Windows'; Checked = ([bool]$t.default -and -not $on); Danger = -not [bool]$t.default }
        }
        foreach ($t in @($Script:Tweaks | Where-Object { $_.category -ne 'Cuidado' -and ((@($_.presets) -contains 'gamer') -or (@($_.presets) -contains 'recomendado') -or $_.category -in 'Jogos', 'Desempenho') })) {
            if ($Script:LastStatus -and $Script:LastStatus[$t.id]) { continue }
            $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Sub = $t.description; Group = '2. Otimizações de jogos e desempenho ainda desligadas'; Checked = ($t.risk -eq 'Baixo') }
        }
        if ($r) {
            foreach ($b in @($r['Bloat'])) {
                if ($b.Rec -eq 'nao') { continue }
                $items += @{ Key = "app:$($b.Pkg)"; Title = $b.Name; Sub = $(if ($b.Note) { $b.Note } else { $b.Pkg }); Group = '3. Apps do Windows a remover (voltam só pela Microsoft Store)'; Checked = ($b.Rec -in 'alta', 'media') }
            }
            if ($r['OneDrive']) { $items += @{ Key = 'onedrive'; Title = 'Remover o OneDrive'; Sub = 'Para de sincronizar sua pasta com a nuvem. Seus arquivos online continuam salvos no site do OneDrive.'; Group = '4. Extras'; Checked = $false; Danger = $true } }
            if ($r['Edge']) { $items += @{ Key = 'edge'; Title = 'Remover o Microsoft Edge (mantém o WebView2)'; Sub = 'Tira o navegador Edge e bloqueia ele de voltar sozinho. O WebView2 fica, então Discord, Steam, Office e outros apps que usam ele continuam funcionando. Use outro navegador antes (Chrome, Firefox, Brave).'; Group = '4. Extras'; Checked = $false; Danger = $true }
                $items += @{ Key = 'edgewv'; Title = 'Remover também o WebView2 (não recomendado)'; Sub = 'Só vale se marcar o item acima. Discord, Steam, Office, Widgets e outros apps podem parar de abrir ou pedir para instalar de novo. Dá para reinstalar em Baixar programas > Componentes.'; Group = '4. Extras'; Checked = $false; Danger = $true } }
        }
        Show-AstraPick -Title 'Modo Gamer Extremo' -Sub 'Marcado = vai ser feito. Itens em vermelho desligam coisas que muita gente usa (Xbox, impressora, Bluetooth): marque só se não usa. Nada acontece até você confirmar na próxima tela.' -Items $items -OkText 'Continuar' -Danger -OnOk {
            param($Sel)
            $ids = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
            $pkgs = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
            $od = $Sel -contains 'onedrive'
            $ed = $Sel -contains 'edge'
            $ewv = $ed -and ($Sel -contains 'edgewv')
            if ($ids.Count + $pkgs.Count -eq 0 -and -not $od -and -not $ed) { return }
            $txt = "Vou criar um ponto de restauração e depois aplicar $($ids.Count) ajuste(s)"
            if ($pkgs.Count) { $txt += ", remover $($pkgs.Count) app(s) do Windows" }
            if ($od) { $txt += ', remover o OneDrive' }
            if ($ed) { $txt += $(if ($ewv) { ', remover o Microsoft Edge e o WebView2' } else { ', remover o Microsoft Edge (o WebView2 fica)' }) }
            $txt += '. Leva alguns minutos. Os ajustes podem ser desfeitos aqui mesmo; os apps voltam só pela Store. Reinicie o PC no final.'
            Show-AstraDialog -Title 'Aplicar o Modo Gamer Extremo?' -OkText 'Aplicar agora' -Glyph 0xE7BA -Text $txt -Action @{ Kind = 'custom'; Ids = $ids; Pkgs = $pkgs; OneDrive = $od; Edge = $ed; EdgeWv = $ewv; Run = {
                    param($a)
                    $Script:DiagStale = $true
                    Start-AstraJob -Code $Script:JobExtreme -Arguments @([string[]]$a.Ids, [string[]]$a.Pkgs, [bool]$a.OneDrive, [bool]$a.Edge, [bool]$a.EdgeWv) -OnComplete {
                        param($x)
                        Build-AstraHistory
                        Start-AstraStatusRefresh
                        $Script:ProgData['bloat'] = $null
                        $m = if ($x) { "$($x['Ok']) ajuste(s) aplicado(s)$(if ($x['Fail']) { ", $($x['Fail']) com problema (veja Atividade)" }), $($x['Apps']) app(s) removido(s)." } else { 'Veja os detalhes em Atividade.' }
                        if ($x -and $x['Edge']) { $m += $(if ($x['Edge']['Ok']) { $(if ($x['WebViewRemoved']) { ' Edge e WebView2 removidos.' } else { ' Edge removido (WebView2 mantido).' }) } else { ' O Edge não foi removido (veja Atividade).' }) }
                        Update-AstraEdgeCard
                        if ($x -and $x['Running']) { $m += " Serviços rodando agora: $($x['Running']). Depois de reiniciar esse número cai, porque os que foram para Manual não iniciam mais sozinhos." }
                        Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Modo Gamer Extremo aplicado' -Text "$m Reinicie o PC para tudo fazer efeito. Se algo que você usa parar de funcionar, volte aqui e clique em Desfazer Modo Extremo."
                    }
                }
            }
        }
    }
}

# ---------------- Remover o Edge (mantém WebView2) ----------------
$Script:JobEdgeRemove = @'
param($Wv)
New-AstraRestorePoint -Description 'Astra Cleaner - antes de remover o Edge' | Out-Null
Remove-AstraEdge -RemoveWebView $Wv
'@
$Script:JobEdgeInstall = @'
Install-AstraEdge
'@

function Build-AstraEdgeCard {
    if ($null -eq $Script:EdgeKeepWebView) { $Script:EdgeKeepWebView = $true }
    $bRem = New-AstraDlButton 'Remover Edge' 'Danger' $null { Request-AstraEdgeRemove }
    $bIns = New-AstraDlButton 'Reinstalar Edge' 'Ghost' $null { Request-AstraEdgeInstall }
    $gear = New-AstraGearButton -Title 'Opções do Edge' -Items @(
        @{ Text = 'Manter o WebView2 (recomendado)'; Checkable = $true; Checked = $true; Sub = 'Discord, Steam, Office e Widgets usam o WebView2. Desmarque só se quiser remover ele junto com o Edge.'; ToolTip = 'Marcado: remove só o Edge. Desmarcado: remove o Edge e o WebView2.'; OnToggle = { param($s, $e) $Script:EdgeKeepWebView = [bool]$s.IsChecked } }
    )
    $c = New-AstraToolCard -Title 'Remover o Microsoft Edge' -Sub 'Tira o navegador Edge e impede o Windows de reinstalar ele sozinho. Na engrenagem (⚙) você escolhe se mantém o WebView2 (recomendado). Cria um ponto de restauração antes.' -Glyph 0xE774 -Buttons @($gear, $bRem, $bIns)
    $st = New-AstraText -Text '' -Size 12 -Bold -Color '#A1A1AA' -Wrap
    $st.Margin = New-AstraThickness 0 10 0 0
    [void]$c.Body.Children.Add($st)
    $Script:EdgeStatus = $st; $Script:EdgeBtnRemove = $bRem; $Script:EdgeBtnInstall = $bIns; $Script:EdgeGear = $gear
    return $c.Card
}

function Update-AstraEdgeCard {
    if (-not $Script:EdgeStatus) { return }
    $i = $null
    try { $i = Get-AstraEdgeInfo } catch { }
    if (-not $i) { return }
    $wv = if ($i.WebView2) { "WebView2 instalado ($($i.WebView2))." } else { 'WebView2 não encontrado: ele vai ser instalado antes de remover o Edge.' }
    if ($i.Installed) {
        $Script:EdgeStatus.Text = "Edge instalado$(if ($i.Version) { " ($($i.Version))" }). $wv"
        $Script:EdgeBtnRemove.Content = 'Remover Edge'
        $Script:EdgeBtnRemove.Visibility = 'Visible'; $Script:EdgeBtnInstall.Visibility = 'Collapsed'
        if ($Script:EdgeGear) { $Script:EdgeGear.Visibility = 'Visible' }
    } else {
        $wv = if ($i.WebView2) { "WebView2 instalado ($($i.WebView2))." } else { 'WebView2 não instalado (reinstale em Baixar programas > Componentes se algum app precisar).' }
        $Script:EdgeStatus.Text = "Edge removido$(if ($i.Blocked) { ' e bloqueado de voltar sozinho' }). $wv"
        $Script:EdgeBtnRemove.Content = 'Remover WebView2'
        $Script:EdgeBtnRemove.Visibility = $(if ($i.WebView2) { 'Visible' } else { 'Collapsed' }); $Script:EdgeBtnInstall.Visibility = 'Visible'
        if ($Script:EdgeGear) { $Script:EdgeGear.Visibility = 'Collapsed' }
    }
}

function Request-AstraEdgeRemove {
    if ($Script:Job) { return }
    $i = Get-AstraEdgeInfo
    $keep = if ($null -ne $Script:EdgeKeepWebView) { [bool]$Script:EdgeKeepWebView } else { $true }
    if ($i.Installed) {
        $wv = -not $keep
        $what = if ($wv) { 'remover o Edge e o WebView2' } else { 'remover o Edge (o WebView2 fica)' }
    } else {
        if (-not $i.WebView2) { return }
        $wv = $true
        $what = 'remover o WebView2'
    }
    Show-AstraDialog -Title 'Confirmar remoção' -OkText 'Remover' -Glyph 0xE74D -Text "Vou criar um ponto de restauração e $what. Deixe outro navegador instalado e como padrão antes. Para voltar, use Reinstalar Edge aqui ou Downloads (Edge em Programas, WebView2 em Componentes)." -Action @{ Kind = 'custom'; Wv = $wv; Run = {
            param($a)
            Start-AstraJob -Code $Script:JobEdgeRemove -Arguments @([bool]$a.Wv) -OnComplete {
                param($x)
                Update-AstraEdgeCard
                $ok = $x -and $x['Ok']
                $t = if ($ok) { "Edge removido. $(if ($x['WebViewRemoved']) { 'WebView2 também removido.' } elseif ($x['WebView2']) { "WebView2 continua instalado ($($x['WebView2']))." } else { '' }) O Windows não reinstala o Edge sozinho. Reinicie o PC para sumir de vez da barra e do menu Iniciar." } elseif ($x -and $x['Reason'] -eq 'webview') { 'Cancelado: não consegui instalar o WebView2 antes, e sem ele vários apps parariam de funcionar. Nada foi removido.' } else { 'O desinstalador não concluiu. Reinicie o PC e tente de novo. Detalhes em Atividade.' }
                Show-AstraDialog -Info -Glyph $(if ($ok) { 0xE73E } else { 0xE783 }) -OkText 'Entendi' -Title $(if ($ok) { 'Remoção concluída' } else { 'Remoção não concluída' }) -Text $t
            }
        }
    }
}

function Request-AstraEdgeInstall {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobEdgeInstall -OnComplete {
        param($x)
        Update-AstraEdgeCard
        Show-AstraDialog -Info -Glyph 0xE774 -OkText 'Entendi' -Title 'Microsoft Edge' -Text $(if ($x -and $x['Ok']) { 'Edge reinstalado e liberado para atualizar de novo.' } else { 'Não consegui reinstalar pelo winget. Baixe em microsoft.com/edge (o bloqueio já foi tirado).' })
    }
}

# ---------------- Ferramentas (relatório e RAM) ----------------
function Build-AstraToolsV11 {
    $panel = $Script:UI['ToolsPanel']
    $bRep = New-AstraDlButton 'Gerar relatório' 'Primary' $null { Request-AstraReport }
    $rep = New-AstraToolCard -Title 'Relatório do PC' -Sub 'Gera uma página com peças, temperaturas, discos, drivers, problemas encontrados e desligamentos inesperados. Salva na Área de Trabalho e já copia a versão em texto para colar em fórum ou Discord.' -Glyph 0xE9F9 -Buttons @($bRep)
    $panel.Children.Insert(1, $rep.Card)
    $bRam = New-AstraDlButton 'Liberar agora' 'Primary' $null { Request-AstraPurgeRam }
    $ram = New-AstraToolCard -Title 'Liberar RAM em espera' -Sub 'Devolve como memória livre o cache que o Windows segura "em espera". Ajuda jogos que engasgam por falta de RAM livre. Não fecha nenhum programa.' -Glyph 0xE964 -Buttons @($bRam)
    $panel.Children.Insert(2, $ram.Card)
}

function Initialize-AstraV11 {
    $Script:ProcSort = 'Cpu'
    $Script:ProcRows = @()
    $Script:ProcSeen = $null
    $Script:LastFindings = @()
    Build-AstraProcChips
    Build-AstraToolsV11
    $Script:UI['RiskPanel'].Children.Insert(0, (Build-AstraExtremeCard))
    Update-AstraExtremeCard
    $Script:UI['RiskPanel'].Children.Insert(1, (Build-AstraEdgeCard))
    Update-AstraEdgeCard
    $Script:UI['NavMonitor'].Add_Checked({ Show-AstraPage 'Monitor' })
    $Script:UI['BtnPurgeRam'].Add_Click({ Request-AstraPurgeRam })
    $Script:UI['ChkProcHideSys'].Add_Click({ $Script:ProcSeen = $null; Update-AstraProcView })
}
# ===== src\ui\GuiV12.ps1 =====
# Astra Cleaner Optimizations - tela da v1.2: FPS e latência (checagem para jogos)

$Script:JobGameCheck = @'
Get-AstraGameCheck
'@
$Script:JobSetHz = @'
param($Device, $Hz)
Set-AstraDisplayHz -Device $Device -Hz $Hz
Get-AstraGameCheck
'@
$Script:JobNvLatency = @'
param($Restore)
[void](Set-AstraNvidiaLatency -Restore:$Restore)
Get-AstraGameCheck
'@
$Script:JobMsi = @'
param($Devices)
[void](Enable-AstraMsi -Devices $Devices)
Get-AstraGameCheck
'@

function Start-AstraGameCheck {
    if ($Script:Job) { return }
    $Script:GameLoading = $true
    Show-AstraGameCheck $Script:GameData
    Start-AstraJob -Code $Script:JobGameCheck -OnComplete { param($r) $Script:GameLoading = $false; if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData }
}

function New-AstraCheckRow {
    param([string]$Level, [string]$Title, [string]$Detail = '', [string]$Help = '', [object[]]$Buttons = @())
    $meta = switch ($Level) {
        'ok' { @(0xE73E, '#4ADE80', 'normal') }
        'warn' { @(0xE7BA, '#FACC15', 'improve') }
        'bad' { @(0xE783, '#F87171', 'problem') }
        default { @(0xE946, '#93C5FD', 'normal') }
    }
    $row = New-AstraRow -Tone $meta[2]
    $row.Padding = New-AstraThickness 16 12 16 12
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph $meta[0] -Color $meta[1] -Size 34
    $ic.Margin = New-AstraThickness 0 0 14 0
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$sp.Children.Add((New-AstraText -Text $Title -Size 14 -Bold))
    if ($Detail) { $d = New-AstraText -Text $Detail -Size 12 -Color '#9A9AA3' -Wrap; $d.Margin = New-AstraThickness 0 3 0 0; [void]$sp.Children.Add($d) }
    if ($Help) { $h = New-AstraText -Text $Help -Size 11.5 -Color '#7D8BA8' -Wrap; $h.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($h) }
    [void]$g.Children.Add($sp)
    if ($Buttons.Count) {
        $bs = New-Object System.Windows.Controls.StackPanel
        $bs.Orientation = 'Horizontal'
        $bs.VerticalAlignment = 'Center'
        $bs.Margin = New-AstraThickness 12 0 0 0
        [System.Windows.Controls.Grid]::SetColumn($bs, 2)
        foreach ($b in $Buttons) { [void]$bs.Children.Add($b); $Script:ToolButtons += $b }
        [void]$g.Children.Add($bs)
    }
    $row.Child = $g
    return $row
}

function Get-AstraXmpName {
    param([string]$Board, [string]$Cpu)
    $amd = $Cpu -match 'AMD|Ryzen'
    switch -Regex ($Board) {
        'ASUS' { return $(if ($amd) { 'D.O.C.P. ou EXPO (em Ai Tweaker > Ai Overclock Tuner)' } else { 'XMP (em Ai Tweaker > Ai Overclock Tuner)' }) }
        'Micro-Star|MSI' { return 'A-XMP ou EXPO (botão no topo da tela inicial da BIOS)' }
        'Gigabyte' { return 'XMP/EXPO (em Tweaker > Extreme Memory Profile)' }
        'ASRock' { return 'XMP/EXPO (em OC Tweaker > DRAM Profile)' }
    }
    return 'XMP (Intel) ou DOCP/EXPO (AMD), normalmente na seção de memória ou overclock'
}

function Show-AstraGameCheck {
    param($R)
    $p = $Script:UI['GamePanel']
    $p.Children.Clear()
    if ($Script:GameLoading -and -not $R) { Add-AstraPanelNote $p 'Verificando memória, monitores, placa de vídeo e latência...'; return }
    if (-not $R) { Add-AstraPanelNote $p 'Clique em Verificar.'; return }
    $warns = 0
    [void]$p.Children.Add((New-AstraGameAllCard $R))

    # ---- Ganhos grandes ----
    Add-AstraPanelHeader $p 'Ganhos grandes de FPS'
    $ram = $R['Ram']
    if ($ram) {
        $xmpName = Get-AstraXmpName $R['Board'] $R['Cpu']
        $bios = New-AstraDlButton 'Reiniciar na BIOS' 'Ghost' $null {
            Show-AstraDialog -Title 'Reiniciar direto na BIOS?' -OkText 'Reiniciar agora' -Glyph 0xE777 -Text 'O PC reinicia em 5 segundos e abre a BIOS (UEFI). Salve seus trabalhos antes. Na BIOS, ligue o perfil de memória, salve com F10 e confirme.' -Action @{ Kind = 'custom'; Run = { param($a) Start-Process shutdown.exe -ArgumentList '/r /fw /t 5' -WindowStyle Hidden } }
        }
        $howTo = "Como ligar: reinicie e entre na BIOS (botão Reiniciar na BIOS ao lado, ou aperte Del/F2 ao ligar). Procure $xmpName, escolha o Perfil 1, salve com F10 e confirme. Se o PC não ligar depois, ele volta sozinho depois de 3 tentativas, ou limpe a CMOS."
        if ($ram.Rated -gt 0 -and $ram.Current -lt ($ram.Rated - 100)) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "RAM sem XMP/EXPO: $($ram.Current) MHz, mas o kit é de $($ram.Rated) MHz" -Detail "Sua memória ($($ram.Type), $($ram.TotalGb) GB) está rodando na velocidade básica. Em processadores Ryzen, ligar o perfil costuma dar de 5 a 20% mais FPS e frametime mais estável. É o maior ganho grátis possível." -Help $howTo -Buttons @($bios)))
        } elseif ($ram.Rated -eq 0 -and $ram.Type -eq 'DDR4' -and $ram.Current -le 2666) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "RAM a $($ram.Current) MHz: provavelmente sem XMP/EXPO" -Detail "Quase todo kit DDR4 para jogos é de 3000 a 3600 MHz. Confira a etiqueta do pente ($(@($ram.Parts) -join ', ')). Se for maior que $($ram.Current), ligue o perfil na BIOS." -Help $howTo -Buttons @($bios)))
        } else {
            $rt = if ($ram.Rated -gt 0) { " (o kit é de $($ram.Rated) MHz)" } else { '' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "RAM na velocidade certa: $($ram.Current) MHz $($ram.Type)$rt" -Detail "$($ram.TotalGb) GB · $(@($ram.Parts) -join ', ')"))
        }
        if ($ram.Count -eq 1) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Só 1 pente de memória: single channel' -Detail 'Com um pente só, a memória trabalha com metade da banda. Em Ryzen isso pode custar de 15 a 30% de FPS em muitos jogos. Colocar um segundo pente igual (mesmo modelo e tamanho) é o upgrade mais barato que existe para jogos.'))
        } elseif ($ram.SameChannel) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Os pentes estão no mesmo canal' -Detail "Slots usados: $(@($ram.Slots) -join ', '). Assim a memória fica em single channel. Desligue o PC e mude um pente de lugar: com 2 pentes, quase todas as placas pedem os slots A2 e B2 (o 2º e o 4º a partir do processador). Confira no manual da placa." ))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "Memória em dual channel ($($ram.Count) pentes)" -Detail "Slots: $(@($ram.Slots) -join ', ')"))
        }
    }
    $maxHz = 0
    foreach ($d in @($R['Displays'])) {
        if ($d.MaxHz -gt $maxHz) { $maxHz = $d.MaxHz }
        $name = if ($d.Monitor -and $d.Monitor -notmatch 'Generic|Gen.rico') { $d.Monitor } else { "Monitor $($d.Device -replace '^\\\\\.\\', '')" }
        $res = "$($d.Width)x$($d.Height)"
        if ($d.MaxHz -gt $d.Hz) {
            $warns++
            $b = New-AstraDlButton "Usar $($d.MaxHz) Hz" 'Primary' $d {
                param($s, $e)
                $x = $s.Tag
                Start-AstraJob -Code $Script:JobSetHz -Arguments @([string]$x.Device, [int]$x.MaxHz) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData }
            }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$name está a $($d.Hz) Hz, mas aceita $($d.MaxHz) Hz" -Detail "Você está vendo menos quadros do que o monitor consegue mostrar, e isso aumenta o input lag. Em $res, o máximo oferecido é $($d.MaxHz) Hz." -Buttons @($b)))
        } elseif ($d.EdidHz -gt ($d.MaxHz + 5)) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "$name suporta $($d.EdidHz) Hz, mas o Windows só oferece $($d.MaxHz) Hz" -Detail 'Quase sempre é o cabo ou a entrada: use DisplayPort (ou HDMI 2.0 ou mais novo) e ligue o cabo na placa de vídeo, não na placa-mãe. Depois clique em Verificar de novo.'))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$name em $($d.Hz) Hz, o máximo disponível" -Detail "$res · ligado em $($d.Adapter)"))
        }
        if ($R['Nvidia'] -and $d.Adapter -and $d.Adapter -notmatch 'NVIDIA') {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$name está ligado em $($d.Adapter)" -Detail 'O cabo do monitor deve ir na placa de vídeo (as saídas mais baixas, na horizontal, atrás do PC), não nas saídas da placa-mãe. Na placa-mãe, os jogos podem rodar muito pior.'))
        }
    }
    foreach ($g in @($R['Gpu'])) {
        if ($g.MaxWidth -gt 0 -and $g.CurWidth -gt 0 -and $g.CurWidth -lt $g.MaxWidth) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$($g.Name) rodando em x$($g.CurWidth) (deveria ser x$($g.MaxWidth))" -Detail 'A placa de vídeo está com menos vias PCIe do que suporta. Causas comuns: está no slot de baixo (que costuma ser x4), mal encaixada ou com poeira no contato. Coloque no primeiro slot grande, mais perto do processador.'))
        } elseif ($g.CurWidth -gt 0) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$($g.Name): PCIe x$($g.CurWidth) de x$($g.MaxWidth)" -Detail "Geração atual $($g.CurGen) (máxima $($g.MaxGen)). A geração cai em repouso para economizar energia, isso é normal."))
        }
    }
    if ($maxHz -gt 0) {
        $cap = [math]::Max(30, $maxHz - 3)
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title "Limite de FPS recomendado: $cap FPS (monitor de $maxHz Hz)" -Detail "Com G-Sync ou FreeSync ligado, limite o FPS um pouco abaixo da taxa do monitor ($cap) e desligue o V-Sync no jogo: some o tearing sem o atraso do V-Sync. Sem G-Sync/FreeSync em jogos competitivos, deixe o FPS livre e use o NVIDIA Reflex se o jogo tiver." -Help 'Onde limitar: no próprio jogo (melhor), ou no Painel de Controle da NVIDIA > Gerenciar configurações 3D > Taxa de quadros máxima.'))
    }

    # ---- Latência ----
    Add-AstraPanelHeader $p 'Input lag e frametime'
    if ($R['Nvidia']) {
        $bA = New-AstraDlButton $(if ($R['NvidiaApplied']) { 'Aplicar de novo' } else { 'Aplicar' }) 'Primary' $null {
            Show-AstraDialog -Title 'Aplicar o perfil NVIDIA de baixa latência?' -OkText 'Aplicar' -Glyph 0xE7FC -Text 'O Astra baixa o NVIDIA Profile Inspector do GitHub oficial do autor (Orbmu2k), salva um backup das suas configurações personalizadas e aplica no perfil global: energia em "Preferir desempenho máximo", modo de baixa latência Ultra, 1 quadro pré-renderizado e filtragem de textura em alto desempenho. O Profile Inspector não tem assinatura digital: o Astra só baixa ele direto de github.com. Dá para voltar ao padrão aqui mesmo.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobNvLatency -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
        }
        $btns = @($bA)
        if ($R['NvidiaApplied']) {
            $bR = New-AstraDlButton 'Voltar ao padrão' 'Ghost' $null { Start-AstraJob -Code $Script:JobNvLatency -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
            $btns = @($bR, $bA)
        } else { $warns++ }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($R['NvidiaApplied']) { 'ok' } else { 'warn' }) -Title $(if ($R['NvidiaApplied']) { 'Perfil NVIDIA de baixa latência aplicado' } else { 'Configurações da NVIDIA para baixa latência' }) -Detail 'Energia em desempenho máximo (a placa não baixa o clock no meio do jogo), modo de baixa latência Ultra e 1 quadro pré-renderizado (menos input lag quando a placa está no limite) e filtragem de textura em alto desempenho.' -Help 'Em jogos com NVIDIA Reflex (Valorant, CS2, Fortnite, Apex, Warzone...), ligue o Reflex dentro do jogo: ele é ainda melhor e substitui o modo Ultra.' -Buttons $btns))
    }
    $msiOff = @($R['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
    foreach ($m in @($R['Msi'])) {
        $lv = if ($m.On) { 'ok' } elseif ($m.CanSet) { 'warn' } else { 'info' }
        $tt = if ($m.On) { "Modo MSI ligado: $($m.Name)" } else { "Modo MSI desligado: $($m.Name)" }
        $dt = if ($m.On) { "$($m.Class) usando interrupções MSI, com menos latência." } elseif ($m.CanSet) { "$($m.Class) usando interrupções antigas (por linha). O modo MSI reduz a latência de interrupção e pode diminuir micro-travadas. Pede reinício. Pode ser desfeito em Desfazer mudanças." } else { 'Este dispositivo não expõe a opção de MSI.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level $lv -Title $tt -Detail $dt))
    }
    if ($msiOff.Count -gt 0) {
        $warns++
        $bM = New-AstraDlButton "Ligar modo MSI ($($msiOff.Count))" 'Primary' $null {
            $devs = @($Script:GameData['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
            Show-AstraDialog -Title 'Ligar o modo MSI?' -OkText 'Ligar' -Glyph 0xE964 -Text "Liga o modo MSI em $($devs.Count) dispositivo(s). O valor anterior fica salvo e pode ser desfeito em Desfazer mudanças. Recomendo criar um ponto de restauração antes (Ferramentas): em casos raros um dispositivo não funciona bem com MSI, e o ponto de restauração resolve. Reinicie o PC depois." -Action @{ Kind = 'custom'; Devs = $devs; Run = { param($a) Start-AstraJob -Code $Script:JobMsi -Arguments @(, [object[]]$a.Devs) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Build-AstraHistory; Show-AstraGameCheck $Script:GameData; Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie o PC' -Text 'O modo MSI só passa a valer depois de reiniciar.' } } }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Ligar o modo MSI onde ainda falta' -Buttons @($bM)))
    }

    $warns += Add-AstraGameV15 $p $R
    $warns += Add-AstraGameV16 $p $R

    # ---- Prioridade por jogo ----
    Add-AstraPanelHeader $p 'Prioridade fixa por jogo'
    $bAdd = New-AstraDlButton 'Adicionar jogo' 'Primary' $null { Request-AstraGamePriorityAdd }
    [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Abrir jogos sempre com prioridade alta de CPU' -Detail 'Escolha o .exe do jogo e o próprio Windows passa a abrir ele sempre com prioridade Alta de CPU, na placa de vídeo de alto desempenho e sem as "otimizações de tela cheia" (menos input lag em jogos DirectX 9/11). Não precisa do Astra aberto.' -Help 'Escolha o executável do jogo em si (ex.: cs2.exe, VALORANT-Win64-Shipping.exe, FortniteClient-Win64-Shipping.exe), não o launcher. Vale a partir da próxima vez que o jogo abrir.' -Buttons @($bAdd)))
    foreach ($g in @(Get-AstraGamePriorities)) {
        $bRm = New-AstraDlButton 'Remover' 'Ghost' $g.Exe { param($s, $e) Remove-AstraGamePriority -Exe ([string]$s.Tag); Show-AstraGameCheck $Script:GameData }
        $bLv = New-AstraDlButton $(if ($g.Level -eq 3) { 'Usar Acima do normal' } else { 'Usar Alta' }) 'Ghost' $g {
            param($s, $e)
            $x = $s.Tag
            $path = if ($x.Path) { $x.Path } else { $x.Exe }
            try { Set-AstraGamePriority -ExePath $path -Level $(if ($x.Level -eq 3) { 6 } else { 3 }) } catch { Write-AstraLog $_.Exception.Message 'ERRO' }
            Show-AstraGameCheck $Script:GameData
        }
        $det = if ($g.Path) { $g.Path } elseif ($g.ByAstra) { '' } else { 'Configurado fora do Astra.' }
        if ($g.Extras) { $det += " · GPU de alto desempenho · tela cheia sem otimizações$(if ($R['GpuCount'] -le 1) { ' (a escolha de GPU só muda algo em PCs com duas placas)' })" }
        elseif ($g.Path) { $det += ' · Clique em Usar Alta/Acima do normal para também aplicar GPU e tela cheia.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$($g.Exe): prioridade $($g.LevelName)" -Detail $det -Buttons @($bLv, $bRm)))
    }

    # ---- Windows ----
    Add-AstraPanelHeader $p 'Ajustes do Windows para jogos'
    $ids = @($Script:GameWinIds | Where-Object { $_ -ne 'usb-power' })
    $miss = @()
    foreach ($id in $ids) {
        $t = $Script:AllTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if (-not $t) { continue }
        $on = $Script:LastStatus -and $Script:LastStatus[$id]
        if (-not $on) { $miss += $id }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($on) { 'ok' } else { 'warn' }) -Title $t.name -Detail $(if ($on) { 'Ligado.' } else { $t.description })))
    }
    if ($miss.Count -gt 0) {
        $warns++
        $bT = New-AstraDlButton "Aplicar os $($miss.Count) que faltam" 'Primary' $miss {
            param($s, $e)
            $x = @($s.Tag)
            Show-AstraDialog -Title "Aplicar $($x.Count) ajuste(s) para jogos?" -OkText 'Aplicar' -Text 'O estado atual de cada item fica salvo para você desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = $x; RestorePoint = [bool]$Script:RestorePref }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Ligar todos os ajustes de jogos que faltam' -Buttons @($bT)))
    }
    $Script:UI['GameSummary'].Text = if ($warns -eq 0) { 'Tudo certo: seu PC está configurado para o melhor FPS e a menor latência.' } elseif ($warns -eq 1) { 'Encontrei 1 ponto que pode melhorar o FPS ou o input lag.' } else { "Encontrei $warns pontos que podem melhorar o FPS ou o input lag." }
    if ($warns -gt 0) { Set-AstraNavBadge 'Game' ([string]$warns) -Bg '#422006' -Fg '#FDE68A' -Tip 'Pontos para melhorar o FPS e o input lag' } else { Set-AstraNavBadge 'Game' '' }
    Start-AstraStagger $p -Max 12 -StepMs 30 -StartMs 0
}

function Request-AstraGamePriorityAdd {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Jogo (*.exe)|*.exe'
    $dlg.Multiselect = $true
    $dlg.Title = 'Escolha o .exe do jogo'
    $c = @(Get-AstraSteamCommon) | Select-Object -First 1
    if ($c) { $dlg.InitialDirectory = $c }
    if (-not $dlg.ShowDialog()) { return }
    $ok = @(); $err = @()
    foreach ($f in @($dlg.FileNames)) {
        try { Set-AstraGamePriority -ExePath $f -Level 3; $ok += [System.IO.Path]::GetFileName($f) } catch { $err += $_.Exception.Message }
    }
    Show-AstraGameCheck $Script:GameData
    if ($err.Count) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não adicionado' -Text ($err -join ' ') }
    elseif ($ok.Count) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Prioridade fixada' -Text "$($ok -join ', ') vai abrir sempre com prioridade Alta. Se o jogo já estiver aberto, feche e abra de novo." }
}

function Initialize-AstraV12 {
    $Script:GameData = $null
    $Script:GameLoading = $false
    $Script:UI['NavGame'].Add_Checked({ Show-AstraPage 'Game' })
    $Script:UI['BtnGameCheck'].Add_Click({ Start-AstraGameCheck })
}
# ===== src\ui\GuiV15.ps1 =====
# Astra Cleaner Optimizations - tela da v1.5: mais itens na página FPS e latência e drivers antigos em Ferramentas

$Script:JobGameAction = @'
param($Kind, $Arg)
Invoke-AstraGameAction -Kind $Kind -Arg $Arg
'@
$Script:JobOldDrivers = @'
Get-AstraOldDrivers
'@
$Script:JobOldDriversDel = @'
param($Infs)
Remove-AstraOldDrivers -Infs $Infs
'@

function Start-AstraGameAction {
    param([string]$Kind, [string]$Arg = '', [string]$Done = '')
    if ($Script:Job) { return }
    $Script:GameDoneMsg = $Done
    Start-AstraJob -Code $Script:JobGameAction -Arguments @($Kind, $Arg) -OnComplete {
        param($r)
        if ($r) { $Script:GameData = $r }
        Build-AstraHistory
        Show-AstraGameCheck $Script:GameData
        if ($Script:GameDoneMsg) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Pronto' -Text $Script:GameDoneMsg }
    }
}

function New-AstraApplyButton {
    param([string]$Text, [string[]]$Ids, [string]$Title)
    $b = New-AstraDlButton $Text 'Primary' @{ Ids = $Ids; Title = $Title } {
        param($s, $e)
        $x = $s.Tag
        Show-AstraDialog -Title $x.Title -OkText 'Aplicar' -Text 'O estado atual fica salvo para você desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = @($x.Ids); RestorePoint = [bool]$Script:RestorePref }
    }
    return $b
}

# Seções novas da página FPS e latência. Devolve quantos pontos de melhoria encontrou.
function Add-AstraGameV15 {
    param($p, $R)
    $w = 0
    Add-AstraPanelHeader $p 'Rede, USB e áudio'
    $net = $R['Net']
    if ($net -and $net['Count'] -gt 0) {
        $ad = (@($net['Adapters']) -join ', ')
        if ($net['On']) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Rede ajustada para jogos' -Detail "Nagle desligado, sem economia de energia e sem moderação de interrupção em: $ad. Desfaça em Desfazer mudanças se quiser."))
        } else {
            $w++
            $b = New-AstraDlButton 'Aplicar' 'Primary' $null {
                Show-AstraDialog -Title 'Ajustar a rede para jogos?' -OkText 'Aplicar' -Glyph 0xE968 -Text 'Desliga o algoritmo de Nagle (pacotes pequenos saem na hora), a economia de energia da placa de rede (Green Ethernet, EEE e o "permitir desligar este dispositivo") e a moderação de interrupção. Pode baixar o ping e os picos de latência. Usa um pouco mais de CPU, nada perceptível no seu processador. Vale depois de reiniciar. O estado atual fica salvo para desfazer em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'net' -Done 'Rede ajustada. Reinicie o PC para valer.' } }
            }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Rede ainda no modo padrão' -Detail "O Windows junta pacotes pequenos antes de enviar (Nagle) e a placa ($ad) economiza energia, o que pode somar alguns milissegundos e picos de ping." -Buttons @($b)))
        }
    }
    $usbOn = $Script:LastStatus -and $Script:LastStatus['usb-power']
    if ($usbOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Economia de energia do USB e PCIe desligada' -Detail 'Mouse, teclado e hubs USB ficam sempre ativos.')) }
    else {
        $w++
        [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'USB e PCIe podem entrar em economia de energia' -Detail 'O Windows pode suspender o mouse, o teclado e os hubs USB, e reduzir o link PCIe para economizar energia. Isso causa travadinhas no mouse e um pequeno atraso ao "acordar".' -Buttons @((New-AstraApplyButton 'Desligar' @('usb-power') 'Desligar a economia de energia do USB e do PCIe?'))))
    }
    $au = $R['Audio']
    if ($au) {
        $devs = @($au['Devices'])
        $desc = (@($devs | ForEach-Object { "$($_.Name): $(if ($_.Rate) { "$([math]::Round($_.Rate / 1000, 1)) kHz" } else { 'formato desconhecido' })$(if ($_.EnhOff) { ', sem aprimoramentos' } elseif ($_.HasFx) { ', com aprimoramentos' })" }) -join ' · ')
        if ($au['Pending'] -gt 0) {
            $w++
            $b = New-AstraDlButton 'Ajustar' 'Primary' $null {
                Show-AstraDialog -Title 'Ajustar o áudio?' -OkText 'Ajustar' -Glyph 0xE767 -Text 'Desliga os aprimoramentos de áudio (efeitos que somam atraso e às vezes estalos) e coloca a saída em 48 kHz, a taxa que os jogos usam, para o Windows não precisar converter. O som para por 2 segundos enquanto o serviço de áudio reinicia. Dá para desfazer em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'audio' -Done 'Áudio ajustado. Se o Windows não deixou mudar algum item, veja em Atividade e ajuste em Painel de Som > Propriedades > Avançado.' } }
            }
            $bs = New-AstraDlButton 'Abrir Som' 'Ghost' $null { Start-Process 'mmsys.cpl' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Áudio com aprimoramentos ou fora de 48 kHz' -Detail $desc -Buttons @($bs, $b)))
        } elseif ($devs.Count) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Áudio em 48 kHz e sem aprimoramentos' -Detail $desc))
        }
    }

    Add-AstraPanelHeader $p 'Disco, memória e BIOS'
    $pf = $R['Pagefile']
    if ($pf) {
        $where = if ($pf.Auto) { "gerenciado pelo Windows em $(@($pf.Media) -join ', ')" } else { "em $(@($pf.Media) -join ', ')" }
        switch ($pf.Status) {
            'off' {
                $w++
                $b = New-AstraDlButton "Ligar no $($pf.Best)" 'Primary' $pf.Best { param($s, $e) $d = [string]$s.Tag; Start-AstraGameAction -Kind 'pagefile' -Arg $d -Done "Arquivo de paginação ligado no $d. Reinicie o PC para valer." }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Arquivo de paginação desligado' -Detail 'Sem ele, quando a RAM enche o jogo fecha sozinho ou trava, e alguns jogos nem abrem. Com 16 GB isso acontece fácil em jogos pesados com o navegador aberto.' -Buttons @($b)))
            }
            'slow' {
                $w++
                $b = New-AstraDlButton "Mover para $($pf.Best)" 'Primary' $pf.Best { param($s, $e) $d = [string]$s.Tag; Start-AstraGameAction -Kind 'pagefile' -Arg $d -Done "Arquivo de paginação movido para $d. Reinicie o PC para valer." }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "Arquivo de paginação num disco lento ($where)" -Detail "Quando a RAM enche, o Windows usa esse arquivo. No HD isso vira travada longa no jogo. Você tem um disco mais rápido: $($pf.Best) ($($pf.BestMedia))." -Buttons @($b)))
            }
            default { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Arquivo de paginação no disco mais rápido' -Detail "Está $where.")) }
        }
    }
    $dk = $R['Disk']
    if ($dk) {
        $probs = @()
        if ($dk.Trim -eq $false) { $probs += 'TRIM desligado' }
        if (-not $dk.TaskOn) { $probs += 'otimização semanal desligada' }
        $det = "Discos: $(@($dk.Drives) -join ', ')."
        if (@($dk.Unknown).Count) { $det += " O Windows não sabe o tipo de $(@($dk.Unknown) -join ', '); isso é comum em RAID ou adaptadores USB." }
        if ($probs.Count) {
            $w++
            $b = New-AstraDlButton 'Corrigir' 'Primary' $null { Start-AstraGameAction -Kind 'disk' -Done 'TRIM ligado, otimização semanal religada e TRIM enviado aos SSDs.' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "Discos: $($probs -join ' e ')" -Detail "$det Sem TRIM o SSD fica mais lento com o tempo. A otimização semanal faz TRIM no SSD e desfragmenta só o HD (nunca o SSD)." -Buttons @($b)))
        } else {
            $b = New-AstraDlButton 'TRIM agora' 'Ghost' $null { Start-AstraGameAction -Kind 'disk' -Done 'TRIM enviado aos SSDs.' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'TRIM e otimização semanal ligados' -Detail "$det O Windows faz TRIM no SSD e desfragmenta só o HD." -Buttons @($b)))
        }
    }
    $bi = $R['Bios']
    if ($bi -and $bi.Version) {
        $when = if ($bi.Date) { $bi.Date.ToString('dd/MM/yyyy') } else { 'data desconhecida' }
        $bU = New-AstraDlButton 'Página da BIOS' 'Ghost' $bi.Url { param($s, $e) Start-Process ([string]$s.Tag) }
        $help = 'Atualizar a BIOS é seguro se você seguir o manual da placa, mas nunca desligue o PC no meio. Depois de atualizar, o XMP/EXPO costuma voltar desligado: ligue de novo.'
        if ($bi.AgeMonths -ge 18) {
            $w++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "BIOS de $when ($([math]::Floor($bi.AgeMonths / 12)) ano(s) atrás)" -Detail "$($bi.Board), versão $($bi.Version). BIOS mais novas para Ryzen trazem AGESA atualizado: memória mais estável em velocidades altas, correções de travamento e às vezes mais desempenho." -Help $help -Buttons @($bU)))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "BIOS recente ($when)" -Detail "$($bi.Board), versão $($bi.Version)." -Buttons @($bU)))
        }
    }

    Add-AstraPanelHeader $p 'Placa de vídeo'
    if ($R['Nvidia']) {
        $tOn = $Script:LastStatus -and $Script:LastStatus['nv-telemetry']
        if ($tOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Telemetria da NVIDIA desligada')) }
        else { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Telemetria da NVIDIA ligada' -Detail 'O driver e o painel enviam dados de uso. Desligar não muda o FPS, só tira um serviço e envios em segundo plano.' -Buttons @((New-AstraApplyButton 'Desligar' @('nv-telemetry') 'Desligar a telemetria da NVIDIA?')))) }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Cache de shaders ilimitado' -Detail 'Já faz parte do perfil NVIDIA de baixa latência acima: com o cache ilimitado, o driver não apaga shaders compilados e os jogos travam menos ao carregar áreas novas. Se você já aplicou o perfil antes, clique em Aplicar de novo para incluir.'))
    }
    $bSh = New-AstraDlButton 'Limpar' 'Ghost' $null {
        Show-AstraDialog -Title 'Limpar o cache de shaders?' -OkText 'Limpar' -Glyph 0xE74D -Text 'Apaga os shaders compilados da NVIDIA, AMD, DirectX e Steam. Feche os jogos antes. Na próxima vez que cada jogo abrir, ele recompila (o primeiro carregamento demora mais). Use depois de atualizar o driver ou se um jogo começou a travar.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'shaders' -Done 'Cache de shaders limpo. Os jogos recompilam na primeira vez que abrirem.' } }
    }
    [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Limpar cache de shaders' -Detail 'Resolve travadinhas e shaders corrompidos depois de atualizar o driver de vídeo. Também fica em Limpeza.' -Buttons @($bSh)))

    Add-AstraPanelHeader $p 'Segurança x desempenho (Avançado)'
    $vb = $R['Vbs']
    if ($vb -and ($vb.Vbs -or $vb.Hvci) -and $R['AntiCheat'] -and $R['AntiCheat'].On) {
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Isolamento de núcleo (VBS) mantido ligado' -Detail 'A proteção de anti-cheat (página Compatibilidade) está ligada, então o Astra não oferece desligar: o Vanguard e o FACEIT podem exigir.'))
    } elseif ($vb -and ($vb.Vbs -or $vb.Hvci)) {
        $w++
        [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Isolamento de núcleo (VBS/Integridade de memória) ligado' -Detail 'Pode custar de 5 a 10% de FPS. Desligar tira uma proteção contra drivers maliciosos. Alguns anti-cheats (Vanguard do Valorant, FACEIT) podem exigir ele ligado.' -Buttons @((New-AstraApplyButton 'Desligar' @('vbs-off') 'Desligar a Integridade de Memória (VBS)?'))))
    } else {
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Isolamento de núcleo (VBS) desligado' -Detail 'Sem perda de FPS por virtualização de segurança.'))
    }
    $spOn = $Script:LastStatus -and $Script:LastStatus['spectre-off']
    $isRyzen = [string]$R['Cpu'] -match 'Ryzen'
    if ($spOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Proteções Spectre/Meltdown desligadas' -Detail 'Para religar, desfaça em Desfazer mudanças.')) }
    else { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Proteções Spectre/Meltdown ligadas' -Detail $(if ($isRyzen) { 'No seu Ryzen o ganho de desligar é praticamente zero e o risco é real (sites podem ler dados de outros programas). Recomendo deixar ligado.' } else { 'Em CPUs Intel antigas desligar pode render alguns por cento, com risco real de segurança.' }) -Buttons @((New-AstraApplyButton 'Desligar mesmo assim' @('spectre-off') 'Desligar as proteções Spectre e Meltdown?')))) }
    return $w
}

# ---------------- Ferramentas: drivers antigos ----------------
function Request-AstraOldDrivers {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobOldDrivers -OnComplete {
        param($r)
        $list = @($r | Where-Object { $_ })
        if ($list.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nada para remover' -Text 'Não há versões antigas de drivers guardadas. Só a versão atual de cada um está no Windows.'; return }
        $total = ($list | Measure-Object -Property Bytes -Sum).Sum
        $items = @()
        foreach ($d in $list) {
            $items += @{ Key = $d.Inf; Title = "$($d.Provider) · $($d.Original) · versão $($d.Version)"; Sub = "$($d.Class) · $($d.Date) · $(Format-AstraSize $d.Bytes) · a versão em uso é $($d.Newest)"; Group = 'Versões antigas (a mais nova de cada driver fica)'; Checked = $true }
        }
        Show-AstraPick -Title 'Remover drivers antigos' -Sub "Encontrei $($list.Count) versão(ões) antiga(s), $(Format-AstraSize $total) no total. O Windows não deixa remover um driver em uso: esses ficam e aparecem como aviso em Atividade. Faça o backup de drivers antes se quiser garantia." -Items $items -OkText 'Remover' -Danger -OnOk {
            param($Sel)
            $infs = @($Sel | Where-Object { $_ })
            if ($infs.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobOldDriversDel -Arguments @(, [string[]]$infs) -OnComplete {
                param($x)
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Drivers antigos' -Text $(if ($x) { "$($x['Ok']) removido(s). $(if ($x['Busy']) { "$($x['Busy']) estavam em uso e foram mantidos." })" } else { 'Veja Atividade.' })
            }
        }
    }
}

function Build-AstraToolsV15 {
    $panel = $Script:UI['ToolsPanel']
    $b = New-AstraDlButton 'Procurar' 'Primary' $null { Request-AstraOldDrivers }
    $c = New-AstraToolCard -Title 'Remover drivers antigos' -Sub 'O Windows guarda todas as versões antigas de drivers de vídeo, áudio e chipset que você já instalou. Lista as antigas (a mais nova de cada um fica) e remove as que você escolher. Libera espaço, às vezes vários GB.' -Glyph 0xE74D -Buttons @($b)
    $panel.Children.Insert([math]::Min(3, $panel.Children.Count), $c.Card)
}

function Initialize-AstraV15 {
    Build-AstraToolsV15
}
# ===== src\ui\GuiV16.ps1 =====
# Astra Cleaner Optimizations - tela da v1.6: tudo pronto para jogar, Discord/Steam, configs dos jogos, dispositivos e LatencyMon

$Script:JobGameAll = @'
param($Ids, $Net, $Audio, $Disk, $Pagefile, $Nvidia, $Msi, $Hz)
Invoke-AstraGameAll -Ids $Ids -Net $Net -Audio $Audio -Disk $Disk -Pagefile $Pagefile -Nvidia $Nvidia -Msi $Msi -Hz $Hz
'@
$Script:JobDiscord = @'
param($Enabled)
[void](Set-AstraDiscordHw -Enabled $Enabled)
Get-AstraGameCheck
'@
$Script:JobFortnite = @'
param($Restore)
Set-AstraFortnitePerf -Restore:$Restore | Out-Null
Get-AstraGameCheck
'@
$Script:JobIdleDevices = @'
Get-AstraIdleDevices
'@
$Script:JobDevicesOff = @'
param($Ids)
Disable-AstraDevices -Ids $Ids
'@
$Script:JobDevicesOn = @'
Enable-AstraDevices
'@

$Script:GameWinIds = @('game-dvr', 'overlays-off', 'game-mode', 'game-priority', 'hags', 'power-ultimate', 'power-throttling-off', 'network-throttling', 'mouse-accel', 'sticky-keys', 'filter-keys', 'keyboard-fast', 'usb-power', 'windowed-optimizations', 'background-apps', 'background-apps-all', 'timer-global', 'cpu-foreground', 'visual-performance')

# O que o botão "Tudo pronto para jogar" faria agora
function Get-AstraGameAllPlan {
    param($R)
    $plan = [ordered]@{ Ids = @(); Net = $false; Audio = $false; Disk = $false; Pagefile = ''; Nvidia = $false; Msi = @(); Hz = @(); Lines = @() }
    foreach ($d in @($R['Displays'])) { if ($d.MaxHz -gt $d.Hz) { $plan.Hz += $d; $plan.Lines += "Monitor de $($d.Hz) para $($d.MaxHz) Hz" } }
    $ids = @($Script:GameWinIds)
    if ($R['Nvidia']) { $ids += 'nv-telemetry' }
    foreach ($id in $ids) {
        $t = $Script:AllTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($t -and -not ($Script:LastStatus -and $Script:LastStatus[$id])) { $plan.Ids += $id }
    }
    if ($plan.Ids.Count) { $plan.Lines += "$($plan.Ids.Count) ajuste(s) do Windows para jogos" }
    if ($R['Net'] -and $R['Net']['Count'] -gt 0 -and -not $R['Net']['On']) { $plan.Net = $true; $plan.Lines += 'Rede para jogos' }
    if ($R['Audio'] -and $R['Audio']['Pending'] -gt 0) { $plan.Audio = $true; $plan.Lines += 'Áudio em 48 kHz e sem aprimoramentos' }
    if ($R['Disk'] -and ($R['Disk'].Trim -eq $false -or -not $R['Disk'].TaskOn)) { $plan.Disk = $true; $plan.Lines += 'TRIM e otimização de discos' }
    if ($R['Pagefile'] -and $R['Pagefile'].Status -ne 'ok') { $plan.Pagefile = [string]$R['Pagefile'].Best; $plan.Lines += "Arquivo de paginação no $($plan.Pagefile)" }
    if ($R['Nvidia'] -and -not $R['NvidiaApplied']) { $plan.Nvidia = $true; $plan.Lines += 'Perfil NVIDIA de baixa latência' }
    $plan.Msi = @($R['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
    if ($plan.Msi.Count) { $plan.Lines += "Modo MSI em $($plan.Msi.Count) dispositivo(s)" }
    if ($plan.Lines.Count) { $plan.Lines += 'Limpar temporários e liberar a RAM em espera' }
    return $plan
}

function New-AstraGameAllCard {
    param($R)
    $plan = Get-AstraGameAllPlan $R
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush $(if ($plan.Lines.Count) { '#0F1A12' } else { '#101014' })
    $card.BorderBrush = New-AstraBrush $(if ($plan.Lines.Count) { '#166534' } else { '#27272A' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('1', 'auto')
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    [void]$sp.Children.Add((New-AstraText -Text $(if ($plan.Lines.Count) { 'Deixar tudo pronto para jogar' } else { 'Tudo pronto para jogar' }) -Size 16 -Bold -Color $(if ($plan.Lines.Count) { '#BBF7D0' } else { '#E4E4E7' })))
    $t = if ($plan.Lines.Count) { "Aplica de uma vez $($plan.Lines.Count) item(ns) recomendados desta página: $($plan.Lines -join ' · '). Cria um ponto de restauração antes. Não mexe em nada da parte Avançado (cuidado)." } else { 'Tudo o que é recomendado nesta página já está aplicado. O que sobrou abaixo depende de você (BIOS, cabos) ou é opcional.' }
    $d = New-AstraText -Text $t -Size 12 -Color '#A1A1AA' -Wrap
    $d.Margin = New-AstraThickness 0 4 16 0
    [void]$sp.Children.Add($d)
    [void]$g.Children.Add($sp)
    if ($plan.Lines.Count) {
        $b = New-AstraDlButton 'Aplicar tudo' 'Primary' $plan {
            param($s, $e)
            $x = $s.Tag
            Show-AstraDialog -Title 'Deixar tudo pronto para jogar?' -OkText 'Aplicar tudo' -Glyph 0xE7FC -Text "Vou criar um ponto de restauração e aplicar: $($x.Lines -join '; '). Leva de 1 a 3 minutos. Tudo pode ser desfeito em Desfazer mudanças. Reinicie o PC no final." -Action @{ Kind = 'custom'; Plan = $x; Run = {
                    param($a)
                    $p = $a.Plan
                    $Script:DiagStale = $true
                    Start-AstraJob -Code $Script:JobGameAll -Arguments @([string[]]$p.Ids, [bool]$p.Net, [bool]$p.Audio, [bool]$p.Disk, [string]$p.Pagefile, [bool]$p.Nvidia, [object[]]$p.Msi, [object[]]$p.Hz) -OnComplete {
                        param($x)
                        if ($x -and $x['Check']) { $Script:GameData = $x['Check'] }
                        Build-AstraHistory
                        Start-AstraStatusRefresh
                        Show-AstraGameCheck $Script:GameData
                        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Pronto para jogar' -Text "$(if ($x) { "Aplicado: $(@($x['Done']) -join '; ')." } else { 'Veja os detalhes em Atividade.' }) Reinicie o PC para tudo valer."
                    }
                }
            }
        }
        $b.Padding = New-AstraThickness 20 10 20 10
        [System.Windows.Controls.Grid]::SetColumn($b, 1)
        [void]$g.Children.Add($b)
    }
    $card.Child = $g
    return $card
}

# Seções extras da página FPS e latência. Devolve quantos pontos de melhoria encontrou.
function Add-AstraGameV16 {
    param($p, $R)
    $w = 0
    $l = $R['Launchers']
    if ($l -and ($l.Discord -or $l.Steam)) {
        Add-AstraPanelHeader $p 'Programas que ficam abertos junto com o jogo'
        if ($l.Discord) {
            if ($l.DiscordHw) {
                $w++
                $b = New-AstraDlButton 'Desligar' 'Primary' $null {
                    Show-AstraDialog -Title 'Desligar a aceleração de hardware do Discord?' -OkText 'Desligar' -Glyph 0xE7F4 -Text 'O Discord vai ser fechado e a configuração mudada. Ele para de usar a placa de vídeo, que fica livre para o jogo. O Discord passa a usar um pouco mais de processador. Abra o Discord de novo depois. Dá para religar aqui.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobDiscord -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
                }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Discord usando a placa de vídeo' -Detail 'Com a aceleração de hardware ligada, o Discord disputa a GPU com o jogo, principalmente em chamada com vídeo ou transmissão.' -Help 'Desligue também o overlay do Discord: Configurações > Overlay do jogo > desmarque "Ativar overlay no jogo". O Discord não deixa mudar isso por fora.' -Buttons @($b)))
            } else {
                $b = New-AstraDlButton 'Religar' 'Ghost' $null { Start-AstraJob -Code $Script:JobDiscord -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Discord sem aceleração de hardware' -Help 'Confira também: Configurações > Overlay do jogo > desmarcado.' -Buttons @($b)))
            }
        }
        if ($l.Steam) {
            $b = New-AstraDlButton 'Abrir configurações da Steam' 'Ghost' $null { Start-Process 'steam://open/settings' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Steam mais leve' -Detail 'A Steam guarda essas opções na conta e não deixa mudar por fora, então são 3 cliques: Configurações > Interface: desmarque "Aceleração por GPU nas visualizações web" e "Rolagem suave". Configurações > Durante o jogo: desmarque "Ativar o Steam Overlay" se não usa. Feche e abra a Steam.' -Buttons @($b)))
        }
    }

    Add-AstraPanelHeader $p 'Configurações dentro dos jogos'
    $ig = $R['InGame']
    $any = $false
    if ($ig -and $ig.Fortnite) {
        $any = $true
        $btn = @()
        if ($ig.FortnitePerf) {
            if ($ig.FortniteBackup) { $btn += New-AstraDlButton 'Restaurar original' 'Ghost' $null { Start-AstraJob -Code $Script:JobFortnite -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
        } else {
            $w++
            $btn += New-AstraDlButton 'Aplicar' 'Primary' $null { Start-AstraJob -Code $Script:JobFortnite -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($ig.FortnitePerf) { 'ok' } else { 'warn' }) -Title $(if ($ig.FortnitePerf) { 'Fortnite no modo Desempenho' } else { 'Fortnite: ligar o modo Desempenho' }) -Detail 'O modo Desempenho é o que mais dá FPS no Fortnite, principalmente em placas como a sua. O Astra também desliga V-Sync, desfoque de movimento e grama, e guarda o arquivo original. Feche o Fortnite antes.' -Help 'No jogo: NVIDIA Reflex em "Ligado + Impulso", limite de FPS igual ou um pouco abaixo da taxa do monitor, distância de visão Média/Distante.' -Buttons $btn))
    }
    if ($ig -and $ig.Cs2) {
        $any = $true
        $b = New-AstraDlButton 'Copiar opções' 'Ghost' $null { [System.Windows.Clipboard]::SetText('-novid -fullscreen +fps_max 0'); Show-AstraDialog -Info -Glyph 0xE8C8 -OkText 'OK' -Title 'Copiado' -Text 'Na Steam: botão direito no CS2 > Propriedades > Geral > Opções de inicialização, e cole.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'CS2: configurações recomendadas' -Detail 'Opções de inicialização: -novid -fullscreen +fps_max 0 (sem vídeo de abertura, tela cheia e FPS livre).' -Help 'No jogo > Vídeo: Modo de exibição Tela cheia, NVIDIA Reflex "Ligado + Impulso", Sincronização vertical desligada, Antisserrilhamento MSAA 2x ou nenhum, Sombras de Baixa a Média, Detalhes de texturas Baixo, Filtragem de texturas Bilinear, FidelityFX Super Resolution desligado (a não ser que precise de FPS).' -Buttons @($b)))
    }
    if ($ig -and $ig.Valorant) {
        $any = $true
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Valorant: configurações recomendadas' -Detail 'O Valorant salva as configurações na sua conta da Riot e apaga mudanças feitas por fora, então ajuste no jogo:' -Help 'Vídeo > Geral: Tela cheia, FPS limite um pouco acima da taxa do monitor. Gráficos: Renderização multithread LIGADA, Qualidade de material/textura/detalhes Baixa, Vinheta e V-Sync desligados, Antisserrilhamento MSAA 2x, Filtragem anisotrópica 2x, Melhorar nitidez/Bloom/Distorção/Sombras desligados, NVIDIA Reflex "Ligado + Impulso".'))
    }
    if ($ig -and $ig.Lol) {
        $any = $true
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'League of Legends: configurações recomendadas' -Detail 'O LoL também guarda as configurações na conta. Ajuste no jogo e no cliente:' -Help 'Jogo > Vídeo: Modo de janela Tela cheia, Limite de FPS sem limite ou 240, Sombras desligadas, Efeitos e Ambiente Baixo, Esperar sincronização vertical desligado, Antisserrilhamento desligado. Cliente > Configurações > Geral: marque "Ativar modo de baixa especificação" e "Fechar o cliente durante a partida".'))
    }
    if (-not $any) { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Nenhum dos jogos conhecidos foi encontrado' -Detail 'O Astra tem configurações prontas para CS2, Valorant, Fortnite e League of Legends. Instale um deles e clique em Verificar de novo.')) }
    return $w
}

# ---------------- Página Compatibilidade (anti-cheat) ----------------
$Script:JobCompat = @'
Get-AstraAntiCheatState
'@
$Script:JobHvci = @'
param($On)
Set-AstraHvci -On $On
'@

function Start-AstraCompatCheck {
    if ($Script:Job) { return }
    $Script:CompatLoading = $true
    $p = $Script:UI['CompatPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p 'Verificando TPM, Secure Boot, virtualização, Integridade de Memória e IOMMU...'
    Start-AstraJob -Code $Script:JobCompat -OnComplete { param($r) $Script:CompatLoading = $false; $Script:CompatData = $r; Show-AstraCompat }
}

# Um cartão por opção: nome, o que é, estado, quem exige e o que fazer
function New-AstraCompatCard {
    param([string]$Title, [string]$What, $On, [string]$Who, [string]$How = '', [object[]]$Buttons = @(), [string]$OnText = 'Ligado', [string]$OffText = 'Desligado', [int]$Glyph = 0xE72E)
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush '#131315'
    $card.BorderBrush = New-AstraBrush $(if ($On -eq $true) { '#1F3A2A' } elseif ($On -eq $false) { '#3A2F14' } else { '#202023' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 10
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph $Glyph -Color $(if ($On -eq $true) { '#4ADE80' } elseif ($On -eq $false) { '#FACC15' } else { '#A1A1AA' })
    $ic.VerticalAlignment = 'Top'
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-AstraThickness 16 0 16 0
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    $hd = New-Object System.Windows.Controls.WrapPanel
    [void]$hd.Children.Add((New-AstraText -Text $Title -Size 15 -Bold))
    $st = New-AstraBadge -Text $(if ($On -eq $true) { $OnText } elseif ($On -eq $false) { $OffText } else { 'Não deu para ver' }) -Hex $(if ($On -eq $true) { '#4ADE80' } elseif ($On -eq $false) { '#FACC15' } else { '#A1A1AA' })
    $st.Margin = New-AstraThickness 10 2 0 0
    [void]$hd.Children.Add($st)
    [void]$sp.Children.Add($hd)
    $w = New-AstraText -Text $What -Size 12 -Color '#A1A1AA' -Wrap; $w.Margin = New-AstraThickness 0 5 0 0; [void]$sp.Children.Add($w)
    if ($Who) { $x = New-AstraText -Text "Quem pede: $Who" -Size 11.5 -Color '#7D8BA8' -Wrap; $x.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($x) }
    if ($How) { $y = New-AstraText -Text $How -Size 11.5 -Color '#D4D4D8' -Wrap; $y.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($y) }
    [void]$g.Children.Add($sp)
    if ($Buttons.Count) {
        $bs = New-Object System.Windows.Controls.StackPanel
        $bs.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($bs, 2)
        foreach ($b in $Buttons) { $b.Margin = New-AstraThickness 0 3 0 3; $b.HorizontalAlignment = 'Stretch'; [void]$bs.Children.Add($b) }
        [void]$g.Children.Add($bs)
    }
    $card.Child = $g
    return $card
}

function New-AstraBiosButton {
    return (New-AstraDlButton 'Reiniciar na BIOS' 'Ghost' $null {
            Show-AstraDialog -Title 'Reiniciar direto na BIOS?' -OkText 'Reiniciar agora' -Glyph 0xE777 -Text 'O PC reinicia em 5 segundos e abre a BIOS (UEFI). Salve seus trabalhos antes. Ligue a opção, salve com F10 e confirme.' -Action @{ Kind = 'custom'; Run = { param($a) Start-Process shutdown.exe -ArgumentList '/r /fw /t 5' -WindowStyle Hidden } }
        })
}

function Show-AstraCompat {
    $p = $Script:UI['CompatPanel']
    $p.Children.Clear()
    $ac = $Script:CompatData
    if (-not $ac) { Add-AstraPanelNote $p 'Não consegui ler o estado de segurança do PC. Veja Atividade.'; return }

    $intro = New-AstraText -Text 'O Vanguard (Valorant e League of Legends) e o anti-cheat do FACEIT podem recusar o PC se alguma destas opções estiver desligada. Cada jogo avisa o que exige: só mexa no que ele pedir. As que dependem da BIOS o Windows não consegue ligar sozinho, então o Astra explica onde fica.' -Size 12.5 -Color '#A1A1AA' -Wrap
    $intro.Margin = New-AstraThickness 2 0 0 14
    [void]$p.Children.Add($intro)

    # 1. Proteção do Astra
    $tg = New-AstraDlButton $(if ($ac.On) { 'Desligar' } else { 'Ligar' }) $(if ($ac.On) { 'Ghost' } else { 'Primary' }) (-not $ac.On) {
        param($s, $e)
        Set-AstraAntiCheatMode ([bool]$s.Tag)
        $Script:CompatData.On = [bool]$s.Tag
        Show-AstraCompat
        if ($Script:GameData) { Show-AstraGameCheck $Script:GameData }
    }
    $btns = @($tg)
    $how = ''
    if (@($ac.Conflicts).Count) {
        $names = (@($Script:AllTweaks | Where-Object { @($ac.Conflicts) -contains $_.id } | ForEach-Object { $_.name }) -join ', ')
        $how = "Atenção: já está aplicado neste PC: $names. Se algum jogo reclamar, clique em Desfazer."
        $btns += New-AstraDlButton 'Desfazer' 'Primary' @($ac.Conflicts) { param($s, $e) Show-AstraDialog -Title 'Desfazer para o anti-cheat?' -OkText 'Desfazer' -Glyph 0xE7A7 -Text 'Volta exatamente como era antes. Reinicie o PC depois.' -Action @{ Kind = 'undo'; Ids = @($s.Tag) } }
    }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Proteger contra ajustes que quebram anti-cheat' -What 'Quando ligado, o Astra se recusa a aplicar qualquer ajuste que possa fazer o anti-cheat bloquear o PC (hoje: desligar a Integridade de Memória), em qualquer lugar do app, inclusive no "Aplicar tudo".' -On ([bool]$ac.On) -Who 'recomendado para quem joga Valorant, LoL ou FACEIT' -How $how -Buttons $btns -Glyph 0xE83D))

    # 2. Windows 11
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Windows 11' -What $(if ($ac.Win11) { 'Seu PC já está no Windows 11.' } else { 'Seu PC está no Windows 10. O suporte do Windows 10 acabou e alguns anti-cheats estão deixando de aceitar.' }) -On ([bool]$ac.Win11) -OnText 'Instalado' -OffText 'Windows 10' -Who 'FACEIT exige Windows 11 desde 14/10/2026' -How $(if ($ac.Win11) { '' } else { 'Para atualizar, o PC precisa de TPM 2.0 e Secure Boot (abaixo). Depois: Configurações > Windows Update, ou o Assistente de Instalação do Windows 11 no site da Microsoft.' }) -Glyph 0xE7F8))

    $biosAmd = 'Na BIOS (placa AMD): '
    # 3. TPM
    [void]$p.Children.Add((New-AstraCompatCard -Title "TPM $(if ($ac.TpmVer) { $ac.TpmVer } else { '2.0' })" -What 'Chip de segurança que guarda as chaves do Windows. No Ryzen ele já vem dentro do processador (fTPM): só precisa estar ligado.' -On $ac.Tpm -Who 'Vanguard e FACEIT; também é exigido pelo Windows 11' -How $(if ($ac.Tpm) { '' } else { $biosAmd + 'procure "AMD fTPM switch" ou "Firmware TPM" (em Advanced > AMD fTPM Configuration ou Security) e coloque em Enabled. Salve com F10.' }) -Buttons $(if ($ac.Tpm) { @() } else { @((New-AstraBiosButton)) }) -Glyph 0xE8D7))

    # 4. Secure Boot
    $sbHow = if ($ac.SecureBoot -eq $true) { '' } elseif ($null -eq $ac.SecureBoot) { 'O Windows foi instalado no modo antigo (Legacy/MBR), que não tem Secure Boot. É preciso converter o disco para GPT com o mbr2gpt do próprio Windows e trocar a BIOS para UEFI. Faça backup antes: se der errado o Windows não liga.' } else { $biosAmd + 'em Boot (ou Security) > Secure Boot, coloque em Enabled. Se pedir, desligue o CSM antes e escolha "Windows UEFI mode". Salve com F10.' }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Secure Boot' -What 'Garante que só programas assinados carregam antes do Windows, onde cheats de kernel tentam se esconder.' -On $(if ($null -eq $ac.SecureBoot) { $false } else { $ac.SecureBoot }) -OffText $(if ($null -eq $ac.SecureBoot) { 'Indisponível (Legacy)' } else { 'Desligado' }) -Who 'Vanguard e FACEIT; também é exigido pelo Windows 11' -How $sbHow -Buttons $(if ($ac.SecureBoot -eq $false) { @((New-AstraBiosButton)) } else { @() }) -Glyph 0xE72E))

    # 5. Virtualização
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Virtualização do processador (SVM)' -What 'Recurso do processador usado pela Integridade de Memória (abaixo). Não muda o desempenho em jogos.' -On $ac.Virt -Who 'necessária para a Integridade de Memória' -How $(if ($ac.Virt -eq $false) { $biosAmd + 'em Advanced > CPU Configuration (ou OC > Advanced CPU), coloque "SVM Mode" em Enabled. Salve com F10.' } else { '' }) -Buttons $(if ($ac.Virt -eq $false) { @((New-AstraBiosButton)) } else { @() }) -Glyph 0xE950))

    # 6. Integridade de Memória (o Astra consegue ligar/desligar)
    $hv = [bool]($ac.Vbs -and $ac.Hvci)
    $hb = @()
    if ($hv) {
        if (-not $ac.On) { $hb += New-AstraDlButton 'Desligar' 'Ghost' $false { param($s, $e) Show-AstraDialog -Title 'Desligar a Integridade de Memória?' -OkText 'Desligar' -Glyph 0xE72E -Text 'Pode dar alguns % de FPS, mas o Vanguard e o FACEIT podem recusar o PC. Vale depois de reiniciar e pode ser desfeito.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobHvci -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:CompatData = $r }; Build-AstraHistory; Show-AstraCompat } } } } }
    } else {
        $hb += New-AstraDlButton 'Ligar' 'Primary' $true { param($s, $e) Show-AstraDialog -Title 'Ligar a Integridade de Memória?' -OkText 'Ligar' -Glyph 0xE72E -Text 'Liga o isolamento de núcleo (VBS/HVCI). Vale depois de reiniciar. Em placas novas custa de 0 a 5% de FPS. Se algum driver antigo for incompatível, o Windows avisa e não liga. Pode ser desfeito em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobHvci -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:CompatData = $r }; Build-AstraHistory; Show-AstraCompat; Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie o PC' -Text 'A Integridade de Memória só liga depois de reiniciar.' } } } }
        $hb += New-AstraDlButton 'Abrir no Windows' 'Ghost' $null { Start-Process 'windowsdefender://coreisolation' }
    }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Integridade de Memória (VBS/HVCI)' -What 'Também chamada de Isolamento de núcleo. Impede drivers maliciosos de mexer no núcleo do Windows. O Astra consegue ligar e desligar esta sozinho.' -On $hv -Who 'Vanguard pode pedir; FACEIT exige VBS' -How $(if ($hv) { $(if ($ac.On) { 'Mantida ligada pela proteção acima.' } else { '' }) } elseif ($ac.Virt -eq $false) { 'Ligue primeiro a Virtualização (SVM), acima.' } else { '' }) -Buttons $hb -Glyph 0xE83D))

    # 7. IOMMU
    [void]$p.Children.Add((New-AstraCompatCard -Title 'IOMMU (proteção de memória contra dispositivos)' -What 'Impede que placas e dispositivos leiam a memória do jogo por fora, um tipo de cheat por hardware.' -On $ac.Iommu -OffText 'Não detectado' -Who 'FACEIT está passando a exigir aos poucos' -How $(if ($ac.Iommu) { '' } else { $biosAmd + 'em Advanced > AMD CBS > NBIO Common Options, coloque "IOMMU" em Enabled. Salve com F10.' }) -Buttons $(if ($ac.Iommu) { @() } else { @((New-AstraBiosButton)) }) -Glyph 0xE964))

    $foot = New-AstraText -Text 'Fontes: páginas oficiais de requisitos do Vanguard (Riot) e do FACEIT. Os nomes na BIOS mudam um pouco entre marcas; se não achar, procure o manual da sua placa.' -Size 11 -Color '#55555C' -Wrap
    $foot.Margin = New-AstraThickness 2 6 0 0
    [void]$p.Children.Add($foot)
    $bR = New-AstraDlButton 'Verificar de novo' 'Ghost' $null { Start-AstraCompatCheck }
    $bR.HorizontalAlignment = 'Left'; $bR.Margin = New-AstraThickness 0 12 0 0
    [void]$p.Children.Add($bR)
    Start-AstraStagger $p -Max 10 -StepMs 30 -StartMs 0
}

# ---------------- Ferramentas: dispositivos e LatencyMon ----------------
function Request-AstraIdleDevices {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobIdleDevices -OnComplete {
        param($r)
        $list = @($r | Where-Object { $_ })
        if ($list.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nada para desligar' -Text 'Não encontrei dispositivos parados conhecidos neste PC.'; return }
        $items = @()
        foreach ($d in $list) { $items += @{ Key = $d.InstanceId; Title = $d.Name; Sub = $d.Why; Group = $(if ($d.Rec) { 'Seguros de desligar' } else { 'Desligue só se você não usa' }); Checked = [bool]$d.Rec } }
        Show-AstraPick -Title 'Desligar dispositivos que você não usa' -Sub 'Cada dispositivo ligado carrega um driver que pode gerar pequenos atrasos (latência DPC). Os marcados são seguros. Dá para religar tudo no mesmo card em Ferramentas.' -Items $items -OkText 'Desligar' -Danger -OnOk {
            param($Sel)
            $ids = @($Sel | Where-Object { $_ })
            if ($ids.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobDevicesOff -Arguments @(, [string[]]$ids) -OnComplete { param($x) Update-AstraDevicesCard; Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Dispositivos desligados' -Text "$(if ($x) { $x['Ok'] } else { 0 }) dispositivo(s) desligado(s). Para religar, use o botão Religar no mesmo card." }
        }
    }
}

function Update-AstraDevicesCard {
    if (-not $Script:DevOnBtn) { return }
    $n = @(Get-AstraDisabledByAstra).Count
    $Script:DevOnBtn.Visibility = if ($n -gt 0) { 'Visible' } else { 'Collapsed' }
    $Script:DevOnBtn.Content = "Religar ($n)"
}

function Get-AstraLatencyMonExe {
    return @("$env:ProgramFiles\LatencyMon\LatMon.exe", "${env:ProgramFiles(x86)}\LatencyMon\LatMon.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

function Build-AstraToolsV16 {
    $panel = $Script:UI['ToolsPanel']
    $bOff = New-AstraDlButton 'Escolher' 'Primary' $null { Request-AstraIdleDevices }
    $bOn = New-AstraDlButton 'Religar' 'Ghost' $null { if ($Script:Job) { return }; Start-AstraJob -Code $Script:JobDevicesOn -OnComplete { param($x) Update-AstraDevicesCard; Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Dispositivos religados' -Text "$(if ($x) { $x['Ok'] } else { 0 }) dispositivo(s) religado(s)." } }
    $Script:DevOnBtn = $bOn
    $c = New-AstraToolCard -Title 'Desligar dispositivos que você não usa' -Sub 'Áudio HDMI da placa de vídeo, portas seriais, placas de rede paradas e adaptadores virtuais. Menos drivers carregados = menos chance de travadinhas e estalos. Você escolhe numa lista e pode religar.' -Glyph 0xE772 -Buttons @($bOn, $bOff)
    $panel.Children.Insert([math]::Min(3, $panel.Children.Count), $c.Card)
    $bL = New-AstraDlButton 'Abrir LatencyMon' 'Primary' $null {
        $exe = Get-AstraLatencyMonExe
        if ($exe) { Start-Process $exe; return }
        [void](Add-AstraDownload -Item @{ Key = 'Resplendence.LatencyMon'; Name = 'LatencyMon (teste de latência de drivers)'; Cat = 'Ferramentas'; Group = 'Sistema'; Method = 'winget'; Winget = 'Resplendence.LatencyMon'; Match = ''; Rec = $false; Desc = '' })
        Show-AstraDialog -Info -Glyph 0xE896 -OkText 'OK' -Title 'Baixando o LatencyMon' -Text 'Foi para a fila de Downloads. Quando terminar, clique em Abrir LatencyMon de novo.'
    }
    $c2 = New-AstraToolCard -Title 'Teste de latência de drivers' -Sub 'Descobre qual driver causa travadinhas, estalos no som ou o mouse "pulando". Como usar: abra o LatencyMon, clique no Play (▶), use o PC ou jogue por 5 minutos e clique em Stop. Verde = tudo bem. Vermelho: abra a aba Drivers, ordene por "Highest execution" e veja o primeiro da lista. Os culpados mais comuns são rede (ndis.sys, Wi-Fi), placa de vídeo (nvlddmkm.sys) e áudio. Atualizar ou desligar esse driver costuma resolver.' -Glyph 0xE9D9 -Buttons @($bL)
    $panel.Children.Insert([math]::Min(4, $panel.Children.Count), $c2.Card)
}

# ---------------- Ferramentas organizadas por assunto ----------------
function Find-AstraCardTitle {
    param($El)
    if ($El -is [System.Windows.Controls.TextBlock] -and $El.FontWeight.ToOpenTypeWeight() -ge 600 -and $El.FontSize -ge 14 -and $El.Text) { return $El.Text }
    $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($El)
    if ($n -eq 0) {
        $kids = @()
        if ($El -is [System.Windows.Controls.Decorator]) { $kids = @($El.Child) }
        elseif ($El -is [System.Windows.Controls.Panel]) { $kids = @($El.Children) }
        elseif ($El -is [System.Windows.Controls.ContentControl] -and $El.Content -is [System.Windows.DependencyObject]) { $kids = @($El.Content) }
        foreach ($k in $kids) { if ($k) { $t = Find-AstraCardTitle $k; if ($t) { return $t } } }
        return $null
    }
    for ($i = 0; $i -lt $n; $i++) { $t = Find-AstraCardTitle ([System.Windows.Media.VisualTreeHelper]::GetChild($El, $i)); if ($t) { return $t } }
    return $null
}

function Group-AstraToolsPanel {
    $panel = $Script:UI['ToolsPanel']
    $groups = [ordered]@{
        'Jogos e desempenho' = 'Teste antes|Liberar RAM|latência|dispositivos|Relatório'
        'Internet' = 'internet|DNS|rede'
        'Discos e arquivos' = 'disco|duplicados|drivers antigos|Manutenção'
        'Consertar o Windows' = 'Reparar|Explorer|restauração|Windows Update'
    }
    $cards = @($panel.Children)
    $panel.Children.Clear()
    $buckets = [ordered]@{}
    foreach ($g in $groups.Keys) { $buckets[$g] = New-Object System.Collections.ArrayList }
    $buckets['Outros'] = New-Object System.Collections.ArrayList
    foreach ($c in $cards) {
        $title = $null
        try { $title = Find-AstraCardTitle $c } catch { }
        $dest = 'Outros'
        if ($title) { foreach ($g in $groups.Keys) { if ($title -match $groups[$g]) { $dest = $g; break } } }
        [void]$buckets[$dest].Add($c)
    }
    $first = $true
    foreach ($g in $buckets.Keys) {
        if ($buckets[$g].Count -eq 0) { continue }
        $h = New-AstraText -Text $g.ToUpper() -Size 11 -Bold -Color '#71717A'
        $h.Margin = New-AstraThickness 4 $(if ($first) { 4 } else { 22 }) 0 10
        $first = $false
        [void]$panel.Children.Add($h)
        foreach ($c in $buckets[$g]) { [void]$panel.Children.Add($c) }
    }
}

function Initialize-AstraV16 {
    $Script:UI['NavCompat'].Add_Checked({ Show-AstraPage 'Compat' })
    Build-AstraToolsV16
    Update-AstraDevicesCard
    try { Group-AstraToolsPanel } catch { Write-AstraLog "Ferramentas: não deu para agrupar ($($_.Exception.Message))." 'AVISO' }
    $Script:UI['BtnStep1'].Add_Click({ Show-AstraPage 'Diag' })
    $Script:UI['BtnStep2'].Add_Click({ Show-AstraPage 'Game' })
    $Script:UI['BtnStep3'].Add_Click({ Show-AstraPage 'Clean' })
}
# ===== src\ui\GuiFixs.ps1 =====
# Astra Cleaner Optimizations - tela FIXS (v1.8): consertos prontos para jogos. Primeiro: Minecraft Bedrock

$Script:JobBedrockCheck = @'
Get-AstraBedrockState
'@
$Script:JobBedrockFix = @'
param($Ids, $Rp)
Invoke-AstraBedrockFix -Ids $Ids -RestorePoint:$Rp
'@

function Start-AstraBedrockCheck {
    if ($Script:Job) { return }
    $Script:FixsLoading = $true
    $p = $Script:UI['FixsPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p 'Verificando apps da Microsoft, componentes, serviços e bloqueios que o Minecraft Bedrock precisa... (leva uns 10 segundos)'
    Start-AstraJob -Code $Script:JobBedrockCheck -OnComplete { param($r) $Script:FixsLoading = $false; $Script:FixsData = $r; Show-AstraFixs }
}

function Start-AstraBedrockFix {
    param([string[]]$Ids, [string]$Title, [bool]$RestorePoint = $false)
    if ($Script:Job) { return }
    $Script:DiagStale = $true
    $p = $Script:UI['FixsPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p "$Title... Acompanhe em Atividade (embaixo). Instalar apps da Store pode levar alguns minutos."
    Start-AstraJob -Code $Script:JobBedrockFix -Arguments @([string[]]$Ids, [bool]$RestorePoint) -OnComplete {
        param($r)
        if ($r -and $r['State']) { $Script:FixsData = $r['State'] }
        Build-AstraHistory
        Show-AstraFixs
        if (-not $r) { return }
        $txt = ''
        if (@($r['Done']).Count) { $txt += "Feito: $(@($r['Done']) -join ', '). " }
        if (@($r['Fail']).Count) { $txt += "Não deu certo: $(@($r['Fail']) -join ', ') (detalhes em Atividade). " }
        if (@($r['Notes']).Count) { $txt += (@($r['Notes']) -join ' ') + ' ' }
        if (-not $txt) { $txt = 'Nada precisou ser mudado.' }
        $txt += 'Reinicie o PC antes de abrir o Minecraft.'
        Show-AstraDialog -Info -Glyph $(if (@($r['Fail']).Count) { 0xE7BA } else { 0xE73E }) -OkText 'Entendi' -Title $(if (@($r['Fail']).Count) { 'Consertei quase tudo' } else { 'Pronto' }) -Text $txt
    }
}

function New-AstraFixButton {
    param([string]$Text, [string[]]$Ids, [string]$Title, [string]$Confirm, [string]$Style = 'Ghost')
    return (New-AstraDlButton $Text $Style @{ Ids = $Ids; Title = $Title; Confirm = $Confirm } {
            param($s, $e)
            $x = $s.Tag
            Show-AstraDialog -Title "$($x.Title)?" -OkText 'Consertar' -Glyph 0xE90F -Text $x.Confirm -Action @{ Kind = 'custom'; X = $x; Run = { param($a) Start-AstraBedrockFix -Ids $a.X.Ids -Title $a.X.Title } }
        })
}

function Show-AstraFixs {
    $p = $Script:UI['FixsPanel']
    $p.Children.Clear()
    $d = $Script:FixsData
    if (-not $d) { Add-AstraPanelNote $p 'Não consegui verificar. Veja Atividade.'; return }
    $items = @($d['Items'])

    $intro = New-AstraText -Text 'Consertos prontos para jogos que dependem de peças do Windows. O Astra verifica cada peça, mostra o que está faltando ou desligado e conserta com 1 clique. Nada aqui deixa o PC mais lento ou menos seguro.' -Size 12.5 -Color '#A1A1AA' -Wrap
    $intro.Margin = New-AstraThickness 2 0 0 14
    [void]$p.Children.Add($intro)

    # Cartão principal: consertar tudo
    $fixIds = @($items | Where-Object { $_.Fix -and $_.Level -in 'bad', 'warn' } | ForEach-Object { $_.Id })
    $nBad = @($items | Where-Object { $_.Level -eq 'bad' }).Count
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush $(if ($fixIds.Count) { '#0F1A12' } else { '#101014' })
    $card.BorderBrush = New-AstraBrush $(if ($fixIds.Count) { '#166534' } else { '#27272A' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph 0xE7FC -Color $(if ($nBad) { '#F87171' } elseif ($fixIds.Count) { '#FACC15' } else { '#4ADE80' })
    $ic.VerticalAlignment = 'Top'
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-AstraThickness 16 0 16 0
    $sp.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$sp.Children.Add((New-AstraText -Text 'Minecraft Bedrock (Minecraft for Windows)' -Size 16 -Bold -Color $(if ($fixIds.Count) { '#BBF7D0' } else { '#E4E4E7' })))
    $t = if ($fixIds.Count) { "Encontrei $($fixIds.Count) item(ns) para consertar$(if ($nBad) { " ($nBad que impedem o jogo de instalar, abrir ou entrar na conta)" }). O botão conserta tudo de uma vez, com ponto de restauração antes." } else { 'Tudo o que o Minecraft Bedrock precisa está instalado e ligado. Se ainda der erro, use as ferramentas no fim da página.' }
    $dt = New-AstraText -Text $t -Size 12 -Color '#A1A1AA' -Wrap
    $dt.Margin = New-AstraThickness 0 4 0 0
    [void]$sp.Children.Add($dt)
    [void]$g.Children.Add($sp)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 2)
    if ($fixIds.Count) {
        $b = New-AstraDlButton 'Consertar tudo' 'Primary' $fixIds {
            param($s, $e)
            $ids = @($s.Tag)
            Show-AstraDialog -Title 'Consertar o Minecraft Bedrock?' -OkText 'Consertar tudo' -Glyph 0xE7FC -Text "Vou criar um ponto de restauração e consertar $($ids.Count) item(ns): ligar os serviços necessários, tirar bloqueios (com backup), instalar o que estiver faltando e registrar de novo os apps danificados. Apps da Store são instalados pelo winget; se algum não der, a página dele abre na Store. Leva de 2 a 10 minutos." -Action @{ Kind = 'custom'; Ids = $ids; Run = { param($a) Start-AstraBedrockFix -Ids $a.Ids -Title 'Consertando o Minecraft Bedrock' -RestorePoint $true } }
        }
        $b.Margin = New-AstraThickness 0 3 0 3
        [void]$bs.Children.Add($b)
    }
    $bA = New-AstraDlButton 'Abrir o Minecraft' $(if ($fixIds.Count) { 'Ghost' } else { 'Primary' }) $null { try { Start-Process 'minecraft:' } catch { Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Não abriu' -Text 'O Minecraft não está instalado ou não está registrado. Instale pela Microsoft Store.' } }
    $bA.Margin = New-AstraThickness 0 3 0 3
    [void]$bs.Children.Add($bA)
    [void]$g.Children.Add($bs)
    $card.Child = $g
    [void]$p.Children.Add($card)

    # Itens por grupo
    foreach ($grp in 'Jogo', 'Apps da Microsoft', 'Componentes', 'Serviços do Windows', 'Bloqueios') {
        $list = @($items | Where-Object { $_.Group -eq $grp })
        if (-not $list.Count) { continue }
        Add-AstraPanelHeader $p $grp
        foreach ($it in ($list | Sort-Object @{ Expression = { switch ($_.Level) { 'bad' { 0 } 'warn' { 1 } 'info' { 2 } default { 3 } } } })) {
            $btns = @()
            if ($it.Fix -and $it.Level -ne 'ok') { $btns += New-AstraFixButton -Text 'Consertar' -Ids @($it.Id) -Title "Consertar: $($it.Title)" -Confirm "$($it.Detail)" -Style $(if ($it.Level -eq 'bad') { 'Primary' } else { 'Ghost' }) }
            if ($it.Store) { $btns += New-AstraDlButton 'Abrir na Store' 'Ghost' $it.Store { param($s, $e) Start-Process "ms-windows-store://pdp/?productid=$($s.Tag)" } }
            [void]$p.Children.Add((New-AstraCheckRow -Level $it.Level -Title $it.Title -Detail $it.Detail -Buttons $btns))
        }
    }

    # Ferramentas
    Add-AstraPanelHeader $p 'Se ainda não funcionar'
    $tools = @(
        @{ T = 'Fazer backup dos mundos'; S = 'Copia mundos, packs e configurações (versão nova e a antiga UWP) para Documentos\Astra - Backup Minecraft. Faça antes de reinstalar o jogo.'; G = 0xE8C8; Id = 'tool:backup'; C = 'Copia as pastas do Minecraft Bedrock para Documentos\Astra - Backup Minecraft. Nada é apagado.' }
        @{ T = 'Limpar o cache da Microsoft Store'; S = 'O wsreset da Microsoft. Resolve download parado, "Tente novamente" e erros 0x80... na Store.'; G = 0xE719; Id = 'tool:wsreset'; C = 'Roda o wsreset (limpa o cache da Store). A Store pode abrir sozinha no final; é normal.' }
        @{ T = 'Registrar de novo os apps da Xbox e da Store'; S = 'Conserta Store, Xbox Identity Provider e Launcher que abrem e fecham ou não aceitam login.'; G = 0xE72C; Id = 'tool:reregister'; C = 'Registra de novo os apps da Store e da Xbox instalados. Não apaga dados nem desinstala nada.' }
        @{ T = 'Reparar o Gaming Services (ferramenta oficial)'; S = 'Baixa e roda a Gaming Services Repair Tool da Xbox (aka.ms/GamingRepairTool), sem precisar da Microsoft Store. Resolve "falta um componente necessário", "Instalando dependências" travado e erro 0x80073CFC.'; G = 0xE7FC; Id = 'tool:gamingservices'; C = 'Baixa a Gaming Services Repair Tool oficial da Microsoft, confere a assinatura digital e abre ela. Ela roda numa janela preta e no final pergunta Y/N (é só a sua opinião sobre a ferramenta). Seus jogos e saves não são apagados. Reinicie o PC no final.' }
    )
    foreach ($x in $tools) {
        $b = New-AstraFixButton -Text 'Executar' -Ids @($x.Id) -Title $x.T -Confirm $x.C
        $c = New-AstraToolCard -Title $x.T -Sub $x.S -Glyph $x.G -Buttons @($b)
        [void]$p.Children.Add($c.Card)
    }

    $foot = New-AstraText -Text 'Desde a versão 1.21.120 o Minecraft Bedrock no PC usa o formato GDK (pasta C:\XboxGames) e depende do Gaming Services, da conta Xbox e da Microsoft Store (o app Xbox não é necessário). Mundos novos ficam em %AppData%\Minecraft Bedrock. Fontes: suporte da Microsoft (Gaming Services, wsreset) e documentação do GDK.' -Size 11 -Color '#55555C' -Wrap
    $foot.Margin = New-AstraThickness 2 10 0 0
    [void]$p.Children.Add($foot)
    $bR = New-AstraDlButton 'Verificar de novo' 'Ghost' $null { Start-AstraBedrockCheck }
    $bR.HorizontalAlignment = 'Left'; $bR.Margin = New-AstraThickness 0 12 0 0
    [void]$p.Children.Add($bR)
    Start-AstraStagger $p -Max 12 -StepMs 30 -StartMs 0
}

function Initialize-AstraFixs {
    $Script:UI['NavFixs'].Add_Checked({ Show-AstraPage 'Fixs' })
}
# ===== src\ui\GuiSearch.ps1 =====
# ---------------- Busca: acha qualquer página, ajuste, ferramenta, conserto ou download ----------------
# Abre com o botão "Buscar" no topo, Ctrl+K ou Ctrl+F. Setas escolhem, Enter abre, Esc fecha.

# Tira acentos e deixa minúsculo: "Otimização" e "otimizacao" viram a mesma coisa
function ConvertTo-AstraSearchKey {
    param([string]$Text)
    if (-not $Text) { return '' }
    $d = $Text.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $d.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($ch) }
    }
    return $sb.ToString()
}

# Páginas do menu, com palavras que as pessoas costumam procurar
function Get-AstraSearchPages {
    return @(
        @{ Page = 'Dashboard'; Title = 'Início'; Sub = 'Nota do PC e por onde começar'; Glyph = 0xE80F; Words = 'inicio painel nota pontuacao resumo home' }
        @{ Page = 'Diag'; Title = 'Verificar problemas'; Sub = 'Diagnóstico completo do PC'; Glyph = 0xE9D9; Words = 'diagnostico problemas erros saude corrigir desligamento tela azul queda travando lento' }
        @{ Page = 'Game'; Title = 'Jogos: FPS e lag'; Sub = 'O que muda o FPS e o input lag'; Glyph = 0xE7FC; Words = 'fps lag jogos jogo input latencia nvidia msi xmp expo hz monitor ping' }
        @{ Page = 'Tweaks'; Title = 'Ajustes do Windows'; Sub = 'Todos os ajustes com interruptor'; Glyph = 0xE945; Words = 'otimizacoes otimizar ajustes tweaks windows registro privacidade telemetria' }
        @{ Page = 'Clean'; Title = 'Limpar espaço'; Sub = 'Temporários, caches e lixeira'; Glyph = 0xE74D; Words = 'limpeza limpar lixo temporarios temp espaco cache disco cheio' }
        @{ Page = 'Startup'; Title = 'Programas ao ligar'; Sub = 'O que abre junto com o Windows'; Glyph = 0xE7E8; Words = 'inicializacao boot ligar iniciar startup demora para ligar' }
        @{ Page = 'Programs'; Title = 'Meus programas'; Sub = 'Atualizar, instalar e desinstalar'; Glyph = 0xE71D; Words = 'programas apps desinstalar remover atualizar instalar winget bloatware' }
        @{ Page = 'Downloads'; Title = 'Baixar programas'; Sub = 'Drivers, componentes, jogos e programas'; Glyph = 0xE896; Words = 'baixar download drivers componentes visual c++ directx java' }
        @{ Page = 'Monitor'; Title = 'O que está pesando'; Sub = 'Uso de CPU, RAM e disco ao vivo'; Glyph = 0xE9D2; Words = 'processos cpu ram memoria uso pesando gerenciador de tarefas lento' }
        @{ Page = 'Tools'; Title = 'Ferramentas'; Sub = 'Consertos de 1 clique e testes'; Glyph = 0xE90F; Words = 'ferramentas consertar reparar dns internet sfc dism backup relatorio' }
        @{ Page = 'Fixs'; Title = 'FIXS'; Sub = 'Consertos prontos para jogos'; Glyph = 0xE90F; Words = 'fixs fix minecraft bedrock gaming services xbox store consertar jogo nao abre' }
        @{ Page = 'History'; Title = 'Desfazer mudanças'; Sub = 'Tudo o que o Astra mudou'; Glyph = 0xE7A7; Words = 'desfazer historico voltar reverter restaurar' }
        @{ Page = 'Compat'; Title = 'Compatibilidade'; Sub = 'Anti-cheat, TPM, Secure Boot e Windows 11'; Glyph = 0xE72E; Words = 'anti cheat anticheat vanguard valorant lol faceit tpm secure boot windows 11 virtualizacao' }
        @{ Page = 'Risk'; Title = 'Avançado (cuidado)'; Sub = 'Opções que reduzem a segurança'; Glyph = 0xE7BA; Words = 'avancado cuidado defender antivirus firewall remover edge microsoft edge webview extremo modo gamer uac spectre' }
    )
}

# Junta o texto de um cartão (título + descrição) para a busca
function Get-AstraElementText {
    param($El, [int]$Max = 600)
    $sb = New-Object System.Text.StringBuilder
    $stack = New-Object System.Collections.Stack
    $stack.Push($El)
    while ($stack.Count -gt 0 -and $sb.Length -lt $Max) {
        $e = $stack.Pop()
        if ($e -is [System.Windows.Controls.TextBlock]) { if ($e.Text) { [void]$sb.Append(' ').Append($e.Text) }; continue }
        if ($e -is [System.Windows.Controls.Decorator]) { if ($e.Child) { $stack.Push($e.Child) }; continue }
        if ($e -is [System.Windows.Controls.Panel]) { for ($i = $e.Children.Count - 1; $i -ge 0; $i--) { $stack.Push($e.Children[$i]) }; continue }
        if ($e -is [System.Windows.Controls.ContentControl] -and $e.Content -is [System.Windows.DependencyObject]) { $stack.Push($e.Content) }
    }
    return $sb.ToString()
}

# Cartões que já foram montados nas páginas (Ferramentas, Jogos, FIXS, Verificar, Compatibilidade, Avançado)
function Get-AstraSearchCards {
    $out = New-Object System.Collections.Generic.List[object]
    $panels = [ordered]@{ ToolsPanel = 'Tools'; GamePanel = 'Game'; FixsPanel = 'Fixs'; DiagPanel = 'Diag'; CompatPanel = 'Compat'; RiskPanel = 'Risk' }
    $pageNames = @{}
    foreach ($p in (Get-AstraSearchPages)) { $pageNames[$p.Page] = $p.Title }
    foreach ($name in $panels.Keys) {
        $panel = $Script:UI[$name]
        if (-not $panel -or -not ($panel -is [System.Windows.Controls.Panel])) { continue }
        $page = $panels[$name]
        $queue = New-Object System.Collections.Queue
        foreach ($c in @($panel.Children)) { $queue.Enqueue(@($c, 0)) }
        while ($queue.Count -gt 0) {
            $item = $queue.Dequeue(); $el = $item[0]; $depth = $item[1]
            if (-not $el -or $el.Visibility -ne 'Visible') { continue }
            # Grupos (StackPanel/WrapPanel com vários cartões) são abertos; o resto vira um resultado
            if ($el -is [System.Windows.Controls.Panel] -and $el.Children.Count -gt 1 -and $depth -lt 3 -and -not ($el -is [System.Windows.Controls.Grid])) {
                foreach ($c in @($el.Children)) { $queue.Enqueue(@($c, ($depth + 1))) }
                continue
            }
            if ($el -is [System.Windows.Controls.TextBlock]) { continue }
            $title = Find-AstraCardTitle $el
            if (-not $title) { continue }
            $text = Get-AstraElementText $el
            $sub = ($text.Replace($title, '').Trim() -replace '\s+', ' ')
            if ($sub.Length -gt 110) { $sub = $sub.Substring(0, 107).TrimEnd() + '...' }
            $out.Add(@{ Kind = 'card'; Page = $page; El = $el; Title = $title; Sub = $sub; Where = $pageNames[$page]; Glyph = 0xE8A7; Words = $text })
        }
    }
    return $out
}

# Monta a lista completa do que pode ser encontrado
function Get-AstraSearchIndex {
    $idx = New-Object System.Collections.Generic.List[object]
    foreach ($p in (Get-AstraSearchPages)) {
        if (-not $Script:UI["Page$($p.Page)"]) { continue }
        $idx.Add(@{ Kind = 'page'; Page = $p.Page; Title = $p.Title; Sub = $p.Sub; Where = 'Página'; Glyph = $p.Glyph; Words = $p.Words })
    }
    foreach ($t in @(Get-AstraProgTabDefs)) {
        $idx.Add(@{ Kind = 'progtab'; Page = 'Programs'; Tab = $t.Key; Title = "$($t.Label) programas"; Sub = 'Aba de Meus programas'; Where = 'Meus programas'; Glyph = 0xE71D; Words = $t.Label })
    }
    foreach ($t in @($Script:AllTweaks)) {
        if (-not $t -or -not $t.name) { continue }
        if ($t.fix) { $page = 'Diag'; $where = 'Verificar problemas' }
        elseif ($t.category -in 'Cuidado', 'Extremo') { $page = 'Risk'; $where = 'Avançado (cuidado)' }
        else { $page = 'Tweaks'; $where = "Ajustes do Windows · $($t.category)" }
        $idx.Add(@{ Kind = 'tweak'; Page = $page; Title = [string]$t.name; Sub = [string]$t.description; Where = $where; Glyph = 0xE945; Words = "$($t.id) $($t.category)" })
    }
    $dl = @()
    if ($Script:Sync -and $Script:Sync.DlItems) { $dl = @($Script:Sync.DlItems) }
    foreach ($d in $dl) {
        if (-not $d -or -not $d.Name) { continue }
        $idx.Add(@{ Kind = 'download'; Page = 'Downloads'; Title = [string]$d.Name; Sub = [string]$d.Desc; Where = "Baixar programas · $($d.Cat)"; Glyph = 0xE896; Words = "$($d.Group) $($d.Winget)" })
    }
    foreach ($c in (Get-AstraSearchCards)) { $idx.Add($c) }
    foreach ($i in $idx) {
        $i.KeyTitle = ConvertTo-AstraSearchKey $i.Title
        $i.KeyAll = ConvertTo-AstraSearchKey ("$($i.Title) $($i.Sub) $($i.Where) $($i.Words)")
    }
    return $idx
}

# Todas as palavras precisam aparecer. Título na frente vale mais.
function Find-AstraSearch {
    param([string]$Query, [int]$Max = 40)
    $q = ConvertTo-AstraSearchKey $Query
    $words = @($q -split '\s+' | Where-Object { $_ })
    if (-not $words.Count) { return @() }
    $hits = New-Object System.Collections.Generic.List[object]
    foreach ($i in $Script:SearchIndex) {
        $ok = $true
        foreach ($w in $words) {
            if ($i.KeyAll.IndexOf($w) -ge 0) { continue }
            # Aceita variações simples: otimizacao ~ otimizacoes, limpeza ~ limpezas
            if ($w.Length -ge 6 -and $i.KeyAll.IndexOf($w.Substring(0, $w.Length - 2)) -ge 0) { continue }
            $ok = $false; break
        }
        if (-not $ok) { continue }
        $score = 0
        if ($i.KeyTitle.StartsWith($q)) { $score += 100 }
        elseif ($i.KeyTitle.Contains($q)) { $score += 60 }
        foreach ($w in $words) { if ($i.KeyTitle.Contains($w)) { $score += 15 } }
        if ($i.Kind -eq 'page') { $score += 10 }
        $hits.Add([pscustomobject]@{ Item = $i; Score = $score })
    }
    return @($hits | Sort-Object -Property @{ Expression = 'Score'; Descending = $true }, @{ Expression = { $_.Item.Title } } | Select-Object -First $Max | ForEach-Object { $_.Item })
}

function New-AstraSearchRow {
    param($Item, [bool]$Selected)
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.Padding = New-AstraThickness 12 9 12 9
    $b.Margin = New-AstraThickness 0 0 0 2
    $b.Background = New-AstraBrush $(if ($Selected) { '#1F1F23' } else { '#00000000' })
    $b.Cursor = 'Hand'
    $b.Tag = $Item
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraText -Text ([string][char][int]$Item.Glyph) -Size 15 -Color '#A1A1AA'
    $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $ic.VerticalAlignment = 'Center'
    $ic.Margin = New-AstraThickness 2 0 14 0
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $t = New-AstraText -Text $Item.Title -Size 13.5 -Bold -Color '#F4F4F5'
    $t.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($t)
    if ($Item.Sub) {
        $s = New-AstraText -Text $Item.Sub -Size 11.5 -Color '#8B8B94'
        $s.TextTrimming = 'CharacterEllipsis'
        $s.Margin = New-AstraThickness 0 2 0 0
        [void]$sp.Children.Add($s)
    }
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$g.Children.Add($sp)
    $w = New-AstraText -Text $Item.Where -Size 11 -Color '#71717A'
    $w.VerticalAlignment = 'Center'
    $w.Margin = New-AstraThickness 14 0 0 0
    [System.Windows.Controls.Grid]::SetColumn($w, 2)
    [void]$g.Children.Add($w)
    $b.Child = $g
    $b.Add_MouseEnter({ param($s, $e) if ($s.Tag -ne $Script:SearchSel) { $s.Background = New-AstraBrush '#18181B' } })
    $b.Add_MouseLeave({ param($s, $e) if ($s.Tag -ne $Script:SearchSel) { $s.Background = New-AstraBrush '#00000000' } })
    $b.Add_MouseLeftButtonUp({ param($s, $e) Open-AstraSearchItem $s.Tag })
    return $b
}

function Update-AstraSearchResults {
    $list = $Script:Search.List
    $list.Children.Clear()
    $q = $Script:Search.Box.Text
    $Script:Search.Hint.Visibility = if ($q) { 'Collapsed' } else { 'Visible' }
    if (-not $q -or -not $q.Trim()) {
        $Script:SearchHits = @(Get-AstraSearchPages | ForEach-Object { $p = $_; $Script:SearchIndex | Where-Object { $_.Kind -eq 'page' -and $_.Page -eq $p.Page } | Select-Object -First 1 })
        $head = New-AstraText -Text 'PÁGINAS' -Size 10.5 -Bold -Color '#71717A'
        $head.Margin = New-AstraThickness 12 4 0 8
        [void]$list.Children.Add($head)
    } else {
        $Script:SearchHits = @(Find-AstraSearch $q)
    }
    if (-not $Script:SearchHits.Count) {
        $none = New-AstraText -Text "Nada encontrado para ""$q"". Tente outra palavra, como fps, limpar, minecraft ou desinstalar." -Size 12.5 -Color '#8B8B94' -Wrap
        $none.Margin = New-AstraThickness 12 14 12 14
        [void]$list.Children.Add($none)
        $Script:SearchSel = $null
        return
    }
    if ($Script:SearchHits -notcontains $Script:SearchSel) { $Script:SearchSel = $Script:SearchHits[0] }
    foreach ($h in $Script:SearchHits) { [void]$list.Children.Add((New-AstraSearchRow -Item $h -Selected ($h -eq $Script:SearchSel))) }
    $Script:Search.CountText.Text = if ($q) { "$($Script:SearchHits.Count) resultado(s)" } else { '' }
}

function Move-AstraSearchSel {
    param([int]$Delta)
    $hits = @($Script:SearchHits)
    if (-not $hits.Count) { return }
    $i = [array]::IndexOf($hits, $Script:SearchSel)
    $i = [math]::Max(0, [math]::Min($hits.Count - 1, $i + $Delta))
    $Script:SearchSel = $hits[$i]
    foreach ($row in @($Script:Search.List.Children)) {
        if ($row -is [System.Windows.Controls.Border] -and $row.Tag) {
            $on = ($row.Tag -eq $Script:SearchSel)
            $row.Background = New-AstraBrush $(if ($on) { '#1F1F23' } else { '#00000000' })
            if ($on) { $row.BringIntoView() }
        }
    }
}

function Show-AstraSearch {
    $Script:SearchIndex = Get-AstraSearchIndex
    $Script:SearchSel = $null
    $Script:Search.Overlay.Visibility = 'Visible'
    $Script:Search.Box.Text = ''
    Update-AstraSearchResults
    Start-AstraFadeIn -El $Script:Search.Card -Ms 180 -Dy -8
    [void]$Script:Search.Box.Focus()
    [void][System.Windows.Input.Keyboard]::Focus($Script:Search.Box)
}

function Hide-AstraSearch { $Script:Search.Overlay.Visibility = 'Collapsed' }

function Open-AstraSearchItem {
    param($Item)
    if (-not $Item) { return }
    Hide-AstraSearch
    Show-AstraPage $Item.Page
    switch ($Item.Kind) {
        'tweak' {
            if ($Item.Page -eq 'Tweaks' -and $Script:UI['SearchBox']) { $Script:UI['SearchBox'].Text = $Item.Title }
        }
        'download' {
            if ($Script:UI['DlSearch']) { $Script:UI['DlSearch'].Text = $Item.Title }
        }
        'progtab' { Set-AstraProgTab $Item.Tab }
        'card' {
            $el = $Item.El
            # Espera a página aparecer e rola até o cartão, com um brilho rápido para achar fácil
            $act = {
                try {
                    $el.BringIntoView()
                    $op = New-Object System.Windows.Media.Animation.DoubleAnimation(0.35, 1.0, [TimeSpan]::FromMilliseconds(900))
                    $el.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $op)
                } catch { }
            }.GetNewClosure()
            [void]$Script:Window.Dispatcher.BeginInvoke([Action]$act, [System.Windows.Threading.DispatcherPriority]::Loaded)
        }
    }
}

function Initialize-AstraSearch {
    $Script:Search = @{}
    $Script:SearchIndex = @()
    $Script:SearchHits = @()

    # ---- Botão no topo, ao lado do "AO VIVO" ----
    $pill = $Script:UI['LivePill']
    $bar = $pill.Parent
    $btn = New-Object System.Windows.Controls.Border
    $btn.CornerRadius = New-Object System.Windows.CornerRadius(14)
    $btn.Background = New-AstraBrush '#141416'
    $btn.BorderBrush = New-AstraBrush '#232326'
    $btn.BorderThickness = New-AstraThickness 1 1 1 1
    $btn.Padding = New-AstraThickness 12 6 10 6
    $btn.Margin = New-AstraThickness 0 0 10 0
    $btn.VerticalAlignment = 'Center'
    $btn.Cursor = 'Hand'
    $btn.ToolTip = 'Procurar qualquer função do Astra (Ctrl+K)'
    [System.Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($btn, $true)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $gi = New-AstraText -Text ([string][char]0xE721) -Size 12 -Color '#A1A1AA'
    $gi.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $gi.VerticalAlignment = 'Center'
    [void]$bs.Children.Add($gi)
    $bt = New-AstraText -Text 'Buscar' -Size 11.5 -Bold -Color '#E4E4E7'
    $bt.Margin = New-AstraThickness 8 0 10 0
    $bt.VerticalAlignment = 'Center'
    [void]$bs.Children.Add($bt)
    $kb = New-Object System.Windows.Controls.Border
    $kb.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $kb.Background = New-AstraBrush '#1F1F23'
    $kb.Padding = New-AstraThickness 6 1 6 1
    $kb.Child = (New-AstraText -Text 'Ctrl K' -Size 10 -Color '#8B8B94')
    [void]$bs.Children.Add($kb)
    $btn.Child = $bs
    $btn.Add_MouseEnter({ param($s, $e) $s.BorderBrush = New-AstraBrush '#3F3F46' })
    $btn.Add_MouseLeave({ param($s, $e) $s.BorderBrush = New-AstraBrush '#232326' })
    $btn.Add_MouseLeftButtonUp({ Show-AstraSearch })
    $bar.Children.Insert($bar.Children.IndexOf($pill), $btn)

    # ---- Janela de busca por cima de tudo ----
    $root = $Script:UI['DialogOverlay'].Parent
    $ov = New-Object System.Windows.Controls.Grid
    $ov.Background = New-AstraBrush '#B3050506'
    $ov.Visibility = 'Collapsed'
    [System.Windows.Controls.Grid]::SetColumnSpan($ov, 2)
    [System.Windows.Controls.Panel]::SetZIndex($ov, 50)
    $ov.Add_MouseLeftButtonDown({ param($s, $e) if ($e.OriginalSource -eq $s) { Hide-AstraSearch } })

    $card = New-Object System.Windows.Controls.Border
    $card.Width = 680
    $card.MaxHeight = 560
    $card.VerticalAlignment = 'Top'
    $card.HorizontalAlignment = 'Center'
    $card.Margin = New-AstraThickness 0 90 0 40
    $card.CornerRadius = New-Object System.Windows.CornerRadius(18)
    $card.Background = New-AstraBrush '#111113'
    $card.BorderBrush = New-AstraBrush '#2A2A2E'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 10 10 10 10
    $sh = New-Object System.Windows.Media.Effects.DropShadowEffect
    $sh.BlurRadius = 40; $sh.ShadowDepth = 8; $sh.Opacity = 0.55; $sh.Color = [System.Windows.Media.Colors]::Black
    $card.Effect = $sh

    $cg = New-Object System.Windows.Controls.Grid
    foreach ($h in 'Auto', '*', 'Auto') {
        $rd = New-Object System.Windows.Controls.RowDefinition
        $rd.Height = if ($h -eq '*') { New-Object System.Windows.GridLength(1, 'Star') } else { [System.Windows.GridLength]::Auto }
        [void]$cg.RowDefinitions.Add($rd)
    }

    # Campo de texto
    $boxWrap = New-Object System.Windows.Controls.Grid
    $boxWrap.Margin = New-AstraThickness 4 2 4 8
    $mg = New-AstraText -Text ([string][char]0xE721) -Size 16 -Color '#8B8B94'
    $mg.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $mg.VerticalAlignment = 'Center'
    $mg.Margin = New-AstraThickness 10 0 0 0
    $mg.IsHitTestVisible = $false
    $box = New-Object System.Windows.Controls.TextBox
    $box.FontSize = 17
    $box.Foreground = New-AstraBrush '#F4F4F5'
    $box.CaretBrush = New-AstraBrush '#E4E4E7'
    $box.Background = New-AstraBrush '#00000000'
    $box.BorderThickness = New-AstraThickness 0 0 0 0
    $box.Padding = New-AstraThickness 38 10 80 10
    $box.VerticalContentAlignment = 'Center'
    $hint = New-AstraText -Text 'O que você quer fazer? Ex.: fps, limpar, minecraft, desinstalar' -Size 15 -Color '#5A5A63'
    $hint.VerticalAlignment = 'Center'
    $hint.Margin = New-AstraThickness 42 0 0 0
    $hint.IsHitTestVisible = $false
    $esc = New-Object System.Windows.Controls.Border
    $esc.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $esc.Background = New-AstraBrush '#1F1F23'
    $esc.Padding = New-AstraThickness 7 2 7 2
    $esc.HorizontalAlignment = 'Right'
    $esc.VerticalAlignment = 'Center'
    $esc.Margin = New-AstraThickness 0 0 10 0
    $esc.Child = (New-AstraText -Text 'Esc' -Size 10.5 -Color '#8B8B94')
    $esc.Cursor = 'Hand'
    $esc.Add_MouseLeftButtonUp({ Hide-AstraSearch })
    foreach ($x in $box, $mg, $hint, $esc) { [void]$boxWrap.Children.Add($x) }
    [void]$cg.Children.Add($boxWrap)

    $line = New-Object System.Windows.Controls.Border
    $line.Height = 1
    $line.Background = New-AstraBrush '#232326'
    $line.VerticalAlignment = 'Bottom'
    $line.Margin = New-AstraThickness -10 0 -10 0
    [void]$boxWrap.Children.Add($line)

    # Resultados
    $sv = New-Object System.Windows.Controls.ScrollViewer
    $sv.VerticalScrollBarVisibility = 'Auto'
    $sv.Margin = New-AstraThickness 0 6 0 0
    [System.Windows.Controls.Grid]::SetRow($sv, 1)
    $list = New-Object System.Windows.Controls.StackPanel
    $sv.Content = $list
    [void]$cg.Children.Add($sv)

    # Rodapé com os atalhos
    $foot = New-Object System.Windows.Controls.DockPanel
    $foot.Margin = New-AstraThickness 12 8 12 2
    [System.Windows.Controls.Grid]::SetRow($foot, 2)
    $keys = New-AstraText -Text '↑ ↓ escolher    Enter abrir    Esc fechar' -Size 11 -Color '#5A5A63'
    [void]$foot.Children.Add($keys)
    $count = New-AstraText -Text '' -Size 11 -Color '#5A5A63'
    $count.HorizontalAlignment = 'Right'
    [void]$foot.Children.Add($count)
    [void]$cg.Children.Add($foot)

    $card.Child = $cg
    [void]$ov.Children.Add($card)
    [void]$root.Children.Add($ov)

    $Script:Search = @{ Overlay = $ov; Card = $card; Box = $box; Hint = $hint; List = $list; CountText = $count; Scroll = $sv }

    $box.Add_TextChanged({ Update-AstraSearchResults })
    $box.Add_PreviewKeyDown({
            param($s, $e)
            switch ($e.Key) {
                'Down' { Move-AstraSearchSel 1; $e.Handled = $true }
                'Up' { Move-AstraSearchSel -1; $e.Handled = $true }
                'Return' { Open-AstraSearchItem $Script:SearchSel; $e.Handled = $true }
                'Escape' { Hide-AstraSearch; $e.Handled = $true }
            }
        })

    # Atalhos globais: Ctrl+K ou Ctrl+F abrem a busca
    $Script:Window.Add_PreviewKeyDown({
            param($s, $e)
            $ctrl = ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control) -ne 0
            if ($ctrl -and ($e.Key -eq 'K' -or $e.Key -eq 'F')) {
                if ($Script:Search.Overlay.Visibility -eq 'Visible') { Hide-AstraSearch } else { Show-AstraSearch }
                $e.Handled = $true
            } elseif ($e.Key -eq 'Escape' -and $Script:Search.Overlay.Visibility -eq 'Visible') {
                Hide-AstraSearch; $e.Handled = $true
            }
        })
}
# ===== src\Main.ps1 =====
# ---------------- Início ----------------
$Script:AstraScriptPath = $PSCommandPath
# Modo manutenção: chamado pela tarefa agendada, sem janela
if ($Maintenance) {
    try { Invoke-AstraMaintenance } catch { Write-AstraLog "Manutenção agendada: $($_.Exception.Message)" 'ERRO' }
    return
}

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if ($PSCommandPath) {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
    } else {
        Write-Host 'O Astra Cleaner precisa ser executado como Administrador. Abra o PowerShell como Administrador e tente de novo.' -ForegroundColor Red
    }
    return
}

$needsRelaunch = ($PSVersionTable.PSEdition -eq 'Core') -or ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA')
if ($needsRelaunch) {
    if ($PSCommandPath) {
        # Interface WPF e ponto de restauração exigem o Windows PowerShell 5.1 em modo STA
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
        return
    }
    Write-Host 'Recomendado executar no Windows PowerShell 5.1 (powershell.exe). Tentando continuar...' -ForegroundColor Yellow
}

# Segurança: tranca a pasta de dados e atualiza a cópia protegida da manutenção agendada
Protect-AstraDataPath
try {
    if (Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção' -ErrorAction SilentlyContinue) {
        [void](Update-AstraMaintCopy -Source $PSCommandPath -Force)
        $t = Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção'
        if (@($t.Actions)[0].Arguments -notmatch [regex]::Escape((Get-AstraMaintCopyPath))) {
            $cfg = Get-AstraMaintConfig
            Set-AstraMaintSchedule -Enabled $true -Day $cfg.Day -Hour $cfg.Hour -ScriptPath $PSCommandPath
        }
    }
} catch { }

$AstraSync = [hashtable]::Synchronized(@{ LogQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]' })
$Script:Sync = $AstraSync

$astraConfig = $AstraTweaksJson | ConvertFrom-Json
$Script:Categories = @($astraConfig.categories)
$Script:AllTweaks = @($astraConfig.tweaks)
# Correções ficam fora da lista de otimizações: aparecem só no Diagnóstico
$Script:Tweaks = @($Script:AllTweaks | Where-Object { -not $_.fix -and $_.category -ne 'Extremo' })
$Script:ExtremeTweaks = @($Script:AllTweaks | Where-Object { $_.category -eq 'Extremo' })
$Script:Categories = @($Script:Categories | Where-Object { $_ -notin 'Correções', 'Cuidado', 'Extremo' })
$Script:RiskTweaks = @($Script:Tweaks | Where-Object { $_.category -eq 'Cuidado' })

Start-AstraGui
