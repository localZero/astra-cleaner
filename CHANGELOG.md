# Changelog

Todas as mudanças importantes do Astra Cleaner Optimizations ficam aqui.
O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e as versões seguem o [SemVer](https://semver.org/lang/pt-BR/).

## [1.8.0]

### Adicionado
- **Botão "Reativar o Windows Update"** (Ferramentas > Consertar o Windows): liga de uma vez tudo o que o Update precisa — serviços (incl. os travados por ACL de um "Windows Update Blocker", destravados como SYSTEM), políticas de bloqueio, pausas e tarefas agendadas. Não deixa pela metade.
- **Menu reorganizado.** As páginas de conserto (Ferramentas, FIXS e Compatibilidade) ficam juntas no grupo **CONSERTAR**; **ACOMPANHAR** reúne "O que está pesando" e "Desfazer mudanças"; o grupo perigoso fica sozinho no fim. Os textos de cada página ficaram mais curtos e diretos, e a FIXS ganhou um ícone próprio.
- **Busca em todo o app.** Botão **Buscar** no topo (ou **Ctrl+K** / **Ctrl+F**) acha qualquer página, ajuste do Windows, ferramenta, conserto, aba de programas ou download pelo nome ou pelo que faz, sem precisar de acento. Setas escolhem, Enter abre e já leva até o item.
- **Nova página FIXS** (menu Acompanhar e consertar): consertos prontos para jogos que dependem de peças do Windows.
- **FIXS: Minecraft Bedrock.** Desde a 1.21.120 o Bedrock no PC é um jogo GDK (pasta `C:\XboxGames`) e precisa de várias peças da Microsoft. O Astra verifica e conserta, com 1 clique ou item por item:
  - **Apps:** Microsoft Store, Instalador de Aplicativos (winget), Gaming Services, Xbox Identity Provider e Xbox TCUI. Instala pelo winget o que falta (ou abre a página na Store) e registra de novo o que está danificado. O app Xbox e o Minecraft Launcher só aparecem como opcionais: o Minecraft não depende deles.
  - **Componentes:** Microsoft GameInput (destrava o "Instalando dependências" e o "Another installation is in progress"), Visual C++ 2015-2022 x64/x86 e VCLibs, baixados da Microsoft com a assinatura conferida.
  - **Serviços:** Gaming Services, Xbox Live (login, saves e rede), conta Microsoft, instalação e licenças da Store, Windows Update, BITS, Otimização de Entrega, Firewall e horário. Desativados voltam ao padrão do Windows; se o ajuste Extremo "Serviços do Xbox" estiver aplicado, ele é desfeito.
  - **Bloqueios:** políticas que bloqueiam a Store, o Windows Update ou a conta Microsoft; endereços da Xbox/Minecraft/Store no arquivo `hosts`; relógio fora do horário. Tudo com backup em `%ProgramData%\AstraCleaner\backups`.
  - **Gaming Services sem a Store:** instalado e reparado pela **Gaming Services Repair Tool** oficial da Xbox (`aka.ms/GamingRepairTool`), com a assinatura da Microsoft conferida antes de rodar.
  - **Ferramentas:** backup dos mundos para Documentos, limpar o cache da Store (`wsreset`), registrar de novo os apps da Xbox e da Store e rodar a ferramenta oficial de reparo do Gaming Services.

## [1.7.1]

### Adicionado
Otimizações tiradas do vídeo "How to make your PC faster and optimize Windows 11 for gaming" (CARPI TECH), todas com desfazer e incluídas no botão **Deixar tudo pronto para jogar**:
- **Timer do Windows preciso para jogos** (`GlobalTimerResolutionRequests`, Windows 11). Sem mexer no HPET/bcdedit, que o Astra continua tratando como prejudicial.
- **Processador favorece o jogo aberto** (`Win32PrioritySeparation` = 0x26).
- **Efeitos visuais em desempenho** ("Ajustar para obter um melhor desempenho", mantendo as fontes suaves).
- **Apps da Store parados em segundo plano em todas as contas** (política `LetAppsRunInBackground`, que funciona no Windows 11 23H2+).
- O "Deixar tudo pronto para jogar" agora termina limpando os temporários e liberando a RAM em espera.

Os outros passos do vídeo (Integridade de Memória, MSI, rede, limpeza de RAM, registro de prioridade de jogos, plano de energia, temporários) já existiam no Astra.

### Documentação
- README redesenhado (banner, logo, FAQ, seções recolhíveis) e **Guia de uso** completo em `docs/GUIA.md`.
- Release automática pelo GitHub Actions: zip, `SHA256SUMS.txt` e notas do changelog a cada tag. Checagem automática de sintaxe e PSScriptAnalyzer a cada push.

## [1.7.0]

### Segurança
- **Pasta de dados trancada.** `%ProgramData%\AstraCleaner` agora só aceita escrita de Administradores e SYSTEM (usuários comuns só leem). Antes, qualquer conta do PC conseguia criar arquivos ali, e o Astra lê esses arquivos como administrador (por exemplo o `state.json` usado no Desfazer). Arquivos que não foram criados pelo Astra vão para `quarentena\` e atalhos (junctions/symlinks) são removidos.
- **Manutenção agendada protegida.** A tarefa semanal roda como administrador. Antes ela apontava para a pasta onde você baixou o Astra (ex.: `D:\`), que qualquer programa sem permissão de admin pode alterar. Agora ela usa uma cópia em `%ProgramData%\AstraCleaner\bin`, atualizada sempre que você abre o Astra. Tarefas antigas são corrigidas sozinhas.
- **Downloads em pasta protegida.** Instaladores (Baixar programas, winget, NVIDIA Profile Inspector) eram salvos em `%TEMP%`, onde um programa comum poderia trocar o arquivo entre a checagem da assinatura e a execução. Agora vão para `%ProgramData%\AstraCleaner\tmp`.
- **NVIDIA Profile Inspector com versão fixa e SHA-256.** Antes era baixada sempre a "última versão" sem conferência. Agora é a 3.0.2.1, e o arquivo é recusado se o hash não bater.

### Documentação
- README novo para o GitHub, `CHANGELOG.md`, `SECURITY.md`, `CONTRIBUTING.md`, modelos de issue e pull request.

## [1.6.4]

- **Uma nota só para o PC**: antes o Início/menu mostravam a pontuação de otimização e a Verificação mostrava a de saúde, com números diferentes. Agora as três mostram a mesma "Nota do PC" (média de otimizações aplicadas e problemas encontrados), com o detalhe ao passar o mouse e no Início.

## [1.6.3]

- **Nova página Compatibilidade** (menu Avançado): uma opção por cartão, cada uma com estado, quem exige e o que fazer: proteção contra ajustes que quebram anti-cheat, Windows 11, TPM, Secure Boot, virtualização (SVM), Integridade de Memória (o Astra liga/desliga, com desfazer) e IOMMU. Botão para reiniciar direto na BIOS. A seção de anti-cheat saiu da página de jogos.

## [1.6.2]

- **Modo anti-cheat** (hoje na página Compatibilidade): bloqueia ajustes que podem fazer o Vanguard (Valorant, LoL) ou o FACEIT recusar o PC (hoje: desligar a Integridade de Memória/VBS), avisa se algum já foi aplicado (com Desfazer) e mostra TPM, Secure Boot, virtualização, VBS/HVCI e IOMMU.
- **Desligamentos inesperados**: quedas com a mesma causa aparecem juntas, e o botão "Já sei, parar de avisar" faz o Astra avisar só de quedas novas.
- **Baixar programas**: filtros mais bonitos, com ícone e contador.

## [1.6.1]

- Correção: desinstalar programas não fica mais parado em "Siga a janela do desinstalador". O Astra fecha o programa antes (se estiver aberto ou na bandeja), usa o modo automático quando o programa oferece, traz a janela do desinstalador para a frente e avisa se ela estiver esperando você. Limite de 10 minutos.

## [1.6]

**App reorganizado** para qualquer pessoa entender:
- Menu em grupos: Início · Deixar o PC mais rápido (Verificar problemas, Jogos: FPS e lag, Ajustes do Windows, Limpar espaço, Programas ao ligar) · Programas (Meus programas, Baixar programas) · Acompanhar e consertar (O que está pesando, Ferramentas, Desfazer mudanças) · Avançado (cuidado).
- Nomes em linguagem simples e explicação de cada página no topo.
- Início com "Por onde começar" em 3 passos.
- Ferramentas separadas por assunto (Jogos e desempenho, Internet, Discos e arquivos, Consertar o Windows).

**Novidades de jogo:**
- **Deixar tudo pronto para jogar**: botão verde no topo de Jogos: FPS e lag que aplica de uma vez tudo o que é recomendado (com ponto de restauração).
- **Overlays desligados em todos os jogos** (Game Bar e otimizações de tela cheia).
- **Discord sem aceleração de hardware** (e guia para o overlay) e **guia da Steam mais leve**.
- **Configurações dentro dos jogos**: Fortnite modo Desempenho aplicado automaticamente (com backup); CS2 com opções de inicialização para copiar; guias para Valorant e LoL.
- **Ferramentas > Desligar dispositivos que você não usa** (com Religar).
- **Ferramentas > Teste de latência de drivers** (LatencyMon, com guia de como ler).

## [1.5]

Página **FPS e latência** ganhou novas seções (tudo com desfazer em Desfazer mudanças):
- **Rede para jogos**: Nagle desligado (TcpAckFrequency/TCPNoDelay), economia de energia da placa de rede (EEE, Green Ethernet, "permitir desligar") e moderação de interrupção desligadas.
- **USB e PCIe**: suspensão seletiva do USB, energia do link PCIe e "permitir desligar" de mouse/teclado/hubs desligados.
- **Áudio**: aprimoramentos desligados e saída em 48 kHz (o Windows pode bloquear em alguns PCs; aí o app avisa).
- **Arquivo de paginação** no disco mais rápido, **TRIM e otimização semanal** conferidos, **BIOS** (versão, idade e link da página da placa).
- **NVIDIA**: cache de shaders ilimitado (no perfil de baixa latência) e telemetria desligada. **Limpar cache de shaders** (também em Limpeza).
- **VBS/Integridade de memória** e **Spectre/Meltdown** com o estado atual e aviso claro.
- **Prioridade por jogo** agora também marca GPU de alto desempenho e desliga as otimizações de tela cheia do .exe.
- Novos ajustes: HAGS, teclado com menor atraso, teclas de aderência e filtragem na lista de jogos.
- **Ferramentas > Remover drivers antigos**: lista as versões velhas guardadas no Windows e remove as escolhidas (as em uso ficam).

## [1.4]

- **FPS e latência > Prioridade fixa por jogo**: escolha o .exe do jogo e o Windows passa a abrir ele sempre com prioridade Alta de CPU (Image File Execution Options > PerfOptions > CpuPriorityClass). Não precisa do Astra aberto. Dá para trocar para "Acima do normal" ou remover (volta o valor anterior). Programas do Windows (explorer, svchost etc.) são bloqueados.

## [1.3.2]

- Remover o Edge agora pergunta: **manter o WebView2 (recomendado)** ou **remover também o WebView2**. Com o Edge já removido, o mesmo card oferece "Remover WebView2".
- **Downloads**: WebView2 Runtime (Componentes) e Microsoft Edge (Programas > Navegadores) para reinstalar quando quiser. Ao baixar o Edge, o bloqueio de reinstalação é tirado automaticamente.

## [1.3.1]

- **CUIDADO > Remover o Microsoft Edge**: remove o navegador Edge pelo desinstalador oficial e bloqueia a reinstalação automática (política do EdgeUpdate). O **WebView2 fica instalado e atualizando**. Se ele não existir separado, é instalado antes. Ponto de restauração antes. Botão "Reinstalar Edge" para voltar (winget).
- Também aparece como item opcional em Modo Gamer Extremo > 4. Extras.
- Método adaptado do script UninstallEdge.ps1 de ave9858 (licença CC0-1.0).

## [1.3]

- **Modo Gamer Extremo > Mínimo absoluto** (marcado por padrão): coloca em Manual todo serviço do Windows (svchost) que liga sozinho e não está na lista de essenciais (áudio, rede, Wi-Fi, firewall, Defender, impressão, temas, WMI, RPC etc.).
- Serviços em Manual continuam podendo iniciar quando algo precisar deles, então nada quebra de vez.
- Serviços de terceiros e drivers (NVIDIA, áudio, antivírus) não são mexidos.
- Meta: cerca de 45 a 60 serviços rodando após reiniciar. O aviso final mostra quantos estão rodando agora.
- "Desfazer Modo Extremo" restaura o tipo de início original de cada serviço.

## [1.2]

- **FPS e latência** (menu novo): checagem do que realmente muda FPS e input lag.
  - RAM sem XMP/EXPO (compara a velocidade atual com a do kit pela etiqueta), single channel e pentes no mesmo canal, com passo a passo para a sua placa-mãe e botão para reiniciar direto na BIOS.
  - Monitor abaixo da taxa máxima (corrige com 1 clique), cabo limitando a taxa e monitor ligado na placa-mãe em vez da placa de vídeo.
  - Placa de vídeo com menos vias PCIe do que suporta.
  - Limite de FPS recomendado para o seu monitor.
  - Perfil NVIDIA de baixa latência (energia em desempenho máximo, baixa latência Ultra, 1 quadro pré-renderizado, textura em alto desempenho) pelo NVIDIA Profile Inspector baixado do GitHub oficial, com backup e volta ao padrão.
  - Modo MSI na placa de vídeo e na rede, com desfazer em Desfazer mudanças.
  - Ajustes do Windows para jogos que ainda faltam, com 1 clique.

## [1.1]

- **Em uso agora** (menu novo): lista ao vivo dos programas que mais usam CPU, RAM e disco/rede, agrupados por programa, com botão Fechar. Processos do Windows ficam ocultos e protegidos.
- **Tempo de boot por programa**: a aba Inicialização mostra quanto cada item atrasa o boot (dados do próprio Windows) e o tempo do último boot.
- **Liberar RAM em espera**: devolve o cache "em espera" como memória livre (Em uso agora e Ferramentas).
- **Etiquetas em cada otimização**: Desempenho, Segurança e Estabilidade, com o efeito de cada uma.
- **Relatório do PC**: página com peças, temperaturas, discos, drivers, problemas e desligamentos; salva na Área de Trabalho e copia a versão em texto para colar em fórum.
- **Modo Gamer Extremo** (área CUIDADO): deixa o Windows no mínimo para jogos. Mostra tudo antes (14 grupos de serviços/tarefas/efeitos com o que cada um faz parar de funcionar, otimizações, apps do Windows e OneDrive), cria ponto de restauração obrigatório e pode ser desfeito com 1 clique (menos apps removidos, que voltam pela Store).

## [1.0]

- **Central de Downloads** (menu novo): drivers, componentes (Visual C++, DirectX, .NET, WebView2...), jogos, programas e ferramentas num lugar só, com filtros por categoria e por estado (não instalado, versão nova, instalado) e busca. Baixa e instala direto, sem abrir sites.
- **Fila de downloads**: vários downloads em sequência, com barra de progresso, tamanho, velocidade, tempo restante e botão Cancelar. Roda em paralelo: dá para usar o resto do app enquanto baixa. Atualizar e instalar em Programas também usam a fila.
- **Segurança clara**: download direto só abre o instalador se a assinatura digital do fabricante for válida (senão apaga o arquivo e avisa). Pelo winget, o instalador é conferido pelo SHA-256 publicado pela Microsoft. Cada item mostra qual verificação foi feita.
- **Drivers**: NVCleanstall (driver NVIDIA limpo, instala e abre), AMD Chipset Software direto de drivers.amd.com (detecta a versão mais nova e compara com a instalada), Intel Driver & Support Assistant e DDU, só o que combina com o seu hardware.
- **Backup e restauração de drivers** (pnputil), para usar depois de formatar.
- **Kit pós-formatação**: salva num arquivo .astrakit os programas instalados (via winget), as otimizações ligadas e o backup dos drivers. No PC formatado, "Usar kit" reinstala e reaplica tudo.
- **Windows Update manual** (Programas > Windows Update): lista as atualizações, você escolhe quais instalar; o serviço liga só durante a tarefa e volta a ficar desligado.
- **Ferramentas novas**: consertar a internet com 1 clique (testa antes e depois), teste de DNS com troca e volta em 1 clique, saúde dos discos (SMART, temperatura, desgaste, TRIM), arquivos duplicados (por conteúdo, vão para a Lixeira) e manutenção agendada semanal.
- **Contadores no menu**: Diagnóstico (problemas), Programas (atualizações) e Downloads (o que falta ou está baixando).

## [0.9]

- **Componentes:** Visual C++ 2005 a 2022 (32 e 64 bits), DirectX, XNA, PhysX, .NET Desktop Runtime, WebView2 e Java, com detecção do que já está instalado e instalação pelo winget.
- **Drivers:** dispositivos com problema, versão e idade dos drivers principais (vídeo, chipset, rede, áudio, armazenamento) e link oficial de cada fabricante e da placa-mãe.
- **Apps do Windows:** cada app mostra o quanto recomendo remover e o efeito real no desempenho.
- **winget:** instalação e reparo direto do GitHub oficial da Microsoft, sem Store e sem Windows Update.

## [0.8]

- **Programas:** atualizar pelo winget, instalar uma lista de programas populares (ou buscar qualquer um), remover apps que vêm com o Windows (para todos os usuários e sem voltar em contas novas) e desinstalar programas com busca de restos, no estilo Revo Uninstaller: pastas vão para a Lixeira e chaves do registro ganham backup .reg antes de apagar.
- **Inicialização avançada (estilo Autoruns):** programas, tarefas agendadas, serviços, drivers e pontos avançados (Winlogon, IFEO, AppInit), com fabricante, assinatura digital e alertas de arquivo ausente ou suspeito. Serviços desligados vão para Manual e voltam ao modo original.
- **Exportar/importar configuração (.astra):** escolha as otimizações, salve o arquivo e carregue em outro PC.
- **Teste antes e depois:** boot, abertura de programas, CPU, disco, ping, RAM, processos e serviços, com a diferença em %.
- **Temperaturas:** GPU NVIDIA (nvidia-smi) e CPU quando a placa-mãe expõe o sensor ACPI.
- Ponto de restauração opcional na janela de confirmação.

## [0.7]

- **Diagnóstico:** nada vem marcado. Problemas ganham um selo vermelho "!" e destaque em azul escuro; cada grupo tem "Marcar todos".
- **Análise de desligamentos:** o botão Analisar lê os eventos do Windows (Kernel-Power 41, 6008, BugCheck, WHEA e erros do Sistema antes da queda) e diz a causa provável de cada desligamento: tela azul (com o significado do código), botão segurado, falha ao voltar da suspensão, erro de hardware ou perda de energia, além do que fazer.
- **Aba CUIDADO:** opções opcionais que reduzem a segurança, todas desligadas por padrão e com o risco explicado: Defender (tempo real), Firewall, SmartScreen, UAC sem avisos, Spectre/Meltdown, atualizações automáticas e Integridade da Memória. O Diagnóstico não acusa como problema o que você escolheu ali.
- **7 otimizações novas:** desligar mais rápido, sem animação de minimizar, Teclas de Filtragem, arquivos ocultos, Explorer em Este Computador, Cortana e botão Visão de Tarefas.

## [0.6]

- **Otimizações mais simples:** uma lista única com um interruptor por item. Ligado = ativa. Mude o que quiser e clique em Aplicar alterações; desligar desfaz e volta ao estado anterior do seu PC.
- **Diagnóstico agrupado:** Problemas encontrados, Melhorias recomendadas, Opcionais, Para saber e Em ordem. Um botão Corrigir tudo aplica o que estiver ligado.
- **Inicialização:** liga e desliga programas que abrem com o Windows (o mesmo mecanismo do Gerenciador de Tarefas).
- **Ferramentas:** reparar arquivos do Windows (DISM + SFC), resetar a rede, limpar DNS, reiniciar o Explorer e criar ponto de restauração.
- **9 otimizações novas,** pesquisadas no AtlasOS, ReviOS e guias de fóruns: Integridade da Memória (VBS, opcional), último acesso NTFS, AutoPlay, destaques da pesquisa, Phone Link, drivers pelo Windows Update, armazenamento reservado, mensagens detalhadas de status e caminho completo no Explorer.
- **Animações:** pílula AO VIVO com CPU e RAM, indicador deslizante no menu, transição entre páginas, interruptores e botões animados, entrada em cascata das listas e contagem animada da pontuação.

