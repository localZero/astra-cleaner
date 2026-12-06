<div align="center">

<img src="../assets/logo.svg" width="72" alt="">

# Guia de uso

Tudo o que o Astra Cleaner faz, página por página.

</div>

---

## Sumário

1. [Antes de começar](#1-antes-de-começar)
2. [Início](#2-início)
3. [Verificar problemas](#3-verificar-problemas)
4. [Jogos: FPS e lag](#4-jogos-fps-e-lag)
5. [Ajustes do Windows](#5-ajustes-do-windows)
6. [Limpar espaço](#6-limpar-espaço)
7. [Programas ao ligar](#7-programas-ao-ligar)
8. [Meus programas](#8-meus-programas)
9. [Baixar programas](#9-baixar-programas)
10. [O que está pesando](#10-o-que-está-pesando)
11. [Ferramentas](#11-ferramentas)
12. [FIXS (consertos para jogos)](#12-fixs-consertos-para-jogos)
13. [Desfazer mudanças](#13-desfazer-mudanças)
14. [Compatibilidade](#14-compatibilidade)
15. [Avançado (cuidado)](#15-avançado-cuidado)
16. [Onde ficam os arquivos](#16-onde-ficam-os-arquivos)
17. [Resolvendo problemas](#17-resolvendo-problemas)

---

## 1. Antes de começar

- Feche jogos e programas pesados.
- Abra pelo `Run-AstraCleaner.bat` e aceite o pedido de administrador.
- Na primeira abertura, o Astra lê o PC por alguns segundos. **Tudo é lido localmente.**
- Quando for aplicar algo, deixe marcada a opção de **ponto de restauração**. Leva cerca de 1 minuto e é a sua rede de segurança extra.

> [!NOTE]
> Ajustes de usuário (os que começam com `HKCU`) valem para a conta que abriu o Astra. Se você elevar com outra conta de administrador, eles vão para essa outra conta.

## 2. Início

> [!TIP]
> **Busca:** em qualquer tela, aperte **Ctrl+K** ou clique em **Buscar** no topo e digite o que quer fazer. A busca acha páginas, ajustes, ferramentas, consertos e downloads, mesmo sem acento. Use as setas e o Enter para abrir.

A tela inicial mostra:

- **Nota do PC:** de 0 a 100. É a média entre os ajustes aplicados e os problemas encontrados. Passe o mouse para ver o detalhe.
- **Uso ao vivo:** processador, memória, disco, temperatura e tempo ligado.
- **Por onde começar:** os 3 passos recomendados.

| Passo | O que fazer |
|---|---|
| 1 | **Verificar problemas** e corrigir o que for importante |
| 2 | **Jogos: FPS e lag** > **Deixar tudo pronto para jogar** (se você joga) |
| 3 | **Limpar espaço** |

## 3. Verificar problemas

O Astra olha o PC inteiro e mostra o que está errado ou atrasando, em ordem de importância:

| Grupo | Significado |
|---|---|
| **Problemas encontrados** | Precisa de atenção. Vem com selo vermelho. |
| **Melhorias recomendadas** | Vale a pena aplicar. |
| **Opcionais** | Depende do seu uso. |
| **Para saber** | Só informação, sem ação. |
| **Em ordem** | O que já está certo. |

Nada vem marcado. Ligue o que quiser corrigir, ou use **Marcar todos** em cada grupo, e clique em **Corrigir**.

Também é encontrado aqui:
- **Configurações prejudiciais** deixadas por outros otimizadores: UAC desligado, Windows Update ou Defender travados, pagefile desligado, HPET forçado, Spectre desligado e outras.
- **Desligamentos inesperados:** o botão **Analisar** lê os eventos do Windows e diz a causa provável de cada queda (tela azul, botão segurado, falta de energia, hardware). Quedas com a mesma causa aparecem juntas. **Já sei, parar de avisar** faz o Astra avisar só de quedas novas.

## 4. Jogos: FPS e lag

### Deixar tudo pronto para jogar

O cartão verde no topo aplica de uma vez tudo o que é recomendado **para o seu PC**:

- ajustes do Windows para jogos (Game DVR e overlays desligados, Modo de Jogo, prioridade de CPU e GPU, timer preciso, efeitos visuais, apps em segundo plano, teclado e mouse);
- monitor na taxa máxima de Hz;
- rede para jogos, áudio, USB e discos;
- perfil NVIDIA de baixa latência e modo MSI, quando o PC tem;
- no final, limpa os temporários e libera a RAM em espera.

Antes, cria um ponto de restauração. Nada da área **Avançado** é aplicado. **Reinicie o PC no final.**

### O que a página confere

| Item | Por que importa |
|---|---|
| **RAM sem XMP/EXPO** | A memória pode estar rodando bem abaixo da velocidade da etiqueta. O Astra mostra o passo a passo na BIOS da sua placa-mãe e um botão para reiniciar direto na BIOS. |
| **Single channel** | Um pente só, ou dois no mesmo canal, corta a banda da memória pela metade. |
| **Monitor abaixo da taxa** | Monitor de 144 Hz rodando a 60 Hz. Corrige com 1 clique. |
| **Cabo no lugar errado** | Monitor ligado na placa-mãe em vez da placa de vídeo. |
| **PCIe** | Placa de vídeo com menos vias do que suporta. |
| **Perfil NVIDIA** | Baixa latência Ultra, energia em desempenho máximo e cache de shaders ilimitado. Usa o NVIDIA Profile Inspector oficial e guarda backup. |
| **Modo MSI** | Interrupções mais rápidas na placa de vídeo e na rede. |
| **Rede** | Nagle e economia de energia da placa de rede desligados. |
| **USB e PCIe** | Sem suspensão do USB e sem economia de energia no link PCIe. |
| **Áudio** | 48 kHz e sem "aprimoramentos". |
| **Arquivo de paginação** | No disco mais rápido. |
| **BIOS** | Versão, idade e link da página da sua placa-mãe. |

### Prioridade fixa por jogo

Escolha o `.exe` do jogo. O Windows passa a abrir ele sempre com prioridade alta, usando a placa de vídeo de alto desempenho e sem as otimizações de tela cheia. Funciona sem o Astra aberto. **Remover** volta como era.

### Programas abertos junto com o jogo

- **Discord:** desliga a aceleração de hardware, para a placa de vídeo ficar livre para o jogo.
- **Steam:** mostra os 3 cliques para deixar a Steam mais leve.

### Dentro dos jogos

- **Fortnite:** aplica o modo Desempenho sozinho, com backup.
- **CS2:** opções de inicialização para copiar.
- **Valorant e LoL:** guias das melhores configurações.

## 5. Ajustes do Windows

Uma lista com um interruptor por ajuste. Cada um mostra **Impacto**, **Risco** e se **precisa reiniciar**.

1. Ligue ou desligue o que quiser.
2. Clique em **Aplicar alterações**.
3. Desligar um ajuste já aplicado volta ao estado anterior do seu PC.

Use a busca e os filtros de categoria (Desempenho, Jogos, Sistema, Privacidade, Interface, Rede) para achar mais rápido.

## 6. Limpar espaço

1. Clique em **Analisar**. O Astra mostra quanto cada item ocupa.
2. Marque o que quer apagar.
3. Clique em **Limpar**.

| Item | Vem marcado |
|---|---|
| Temporários do usuário e do Windows | Sim |
| Cache do Windows Update e da Otimização de Entrega | Sim |
| Miniaturas, despejos de memória e relatórios de erro | Sim |
| Cache dos navegadores | Não |
| Cache de shaders | Não (os jogos recompilam na próxima vez, com alguns travamentos) |
| Lixeira | Não |
| Componentes antigos do Windows (WinSxS) | Não (demora) |

> [!IMPORTANT]
> A limpeza **não pode ser desfeita**. Arquivos em uso são ignorados com segurança. Nada pessoal é apagado.

## 7. Programas ao ligar

Lista o que abre junto com o Windows e **quanto cada item atrasa o boot**, com dados do próprio Windows. Desligar não desinstala nada: é o mesmo mecanismo do Gerenciador de Tarefas.

Para ver tudo o que roda sozinho (tarefas, serviços, drivers), use **Ferramentas > Inicialização avançada**.

## 8. Meus programas

| Aba | O que faz |
|---|---|
| **Atualizar** | Lista o que tem versão nova e atualiza pelo winget. |
| **Instalar** | Programas populares ou busca de qualquer um. |
| **Apps do Windows** | Remove apps que vêm com o Windows, com o quanto vale a pena remover cada um. |
| **Desinstalar** | Desinstala e procura restos: pastas vão para a Lixeira e chaves de registro ganham backup `.reg` antes de apagar. |
| **Windows Update** | Lista as atualizações e você escolhe quais instalar. |

## 9. Baixar programas

Drivers, componentes (Visual C++, DirectX, .NET, WebView2), jogos e ferramentas, baixados direto da fonte oficial.

- Filtre por categoria e por estado: não instalado, versão nova ou instalado.
- Vários downloads entram numa **fila**, com progresso, velocidade e botão **Cancelar**. Dá para usar o resto do app enquanto baixa.
- **Segurança:** downloads diretos só abrem com a assinatura digital do fabricante válida. Pelo winget, o arquivo é conferido pelo SHA-256 da Microsoft. Se algo não bater, o Astra apaga o arquivo e avisa.

## 10. O que está pesando

Os programas que mais usam processador, memória, disco e rede, **ao vivo** e agrupados por programa. O botão **Fechar** encerra o programa. Processos do Windows ficam escondidos e protegidos.

**Liberar RAM em espera** devolve o cache "em espera" como memória livre.

## 11. Ferramentas

Separadas por assunto:

| Assunto | Ferramentas |
|---|---|
| **Jogos e desempenho** | Teste antes e depois, temperaturas, dispositivos que você não usa, teste de latência de drivers (LatencyMon) |
| **Internet** | Consertar a internet com 1 clique, teste de DNS (troca e volta com 1 clique), limpar DNS |
| **Discos e arquivos** | Saúde dos discos (SMART, temperatura, desgaste), arquivos duplicados, drivers antigos |
| **Consertar o Windows** | DISM + SFC, resetar a rede, reiniciar o Explorer, ponto de restauração, inicialização avançada |
| **Backup** | Backup de drivers, kit pós-formatação, exportar e importar ajustes (`.astra`), relatório do PC |
| **Manutenção** | Limpeza semanal automática, no dia e hora que você escolher |

## 12. FIXS (consertos para jogos)

Fica em **Acompanhar e consertar > FIXS**. Consertos prontos para jogos que dependem de peças do Windows. O primeiro é o **Minecraft Bedrock** (Minecraft for Windows).

Desde a versão 1.21.120 o Bedrock no PC usa o formato GDK (pasta `C:\XboxGames`) e depende do Gaming Services, da conta Xbox e da Microsoft Store. O Astra verifica cada peça e mostra o que está faltando:

| Grupo | O que verifica |
|---|---|
| **Jogo** | Versão do Windows (build 19041 ou mais novo) e se o Minecraft está instalado no formato novo (GDK). |
| **Apps da Microsoft** | Microsoft Store, Instalador de Aplicativos (winget), Gaming Services, Xbox Identity Provider e Xbox TCUI. Instala o que falta e registra de novo o que está danificado. App Xbox e Minecraft Launcher aparecem só como opcionais (o Minecraft não depende deles). |
| **Componentes** | Microsoft GameInput (destrava o "Instalando dependências" e o "Another installation is in progress"), Visual C++ 2015-2022 x64/x86 e VCLibs. Baixados da Microsoft, com a assinatura conferida. |
| **Serviços do Windows** | Gaming Services, autenticação e rede da Xbox Live, conta Microsoft, instalação e licenças da Store, Windows Update, BITS, Otimização de Entrega, Firewall e horário. Religa os que foram desativados por otimizadores. Se o ajuste Extremo "Serviços do Xbox" estiver aplicado, ele é desfeito. |
| **Bloqueios** | Políticas que bloqueiam a Store, o Windows Update ou a conta Microsoft; endereços da Xbox, Minecraft ou Store bloqueados no arquivo `hosts`; relógio do PC fora do horário (o login da Xbox falha). Tudo com backup antes. |

O botão **Consertar tudo** cria um ponto de restauração e conserta tudo de uma vez. Cada item também tem o próprio botão **Consertar**.

**Se ainda não funcionar:** fazer backup dos mundos (vai para `Documentos\Astra - Backup Minecraft`), limpar o cache da Store (`wsreset`), registrar de novo os apps da Xbox e da Store e reparar o Gaming Services com a **Gaming Services Repair Tool** oficial da Xbox (baixada de `aka.ms/GamingRepairTool`, sem precisar da Microsoft Store, com a assinatura conferida).

## 13. Desfazer mudanças

Tudo o que o Astra mudou, com data. Clique em **Desfazer** num item ou desfaça tudo. Cada ajuste volta **exatamente** como estava no seu PC antes.

## 14. Compatibilidade

Uma opção por cartão, cada uma com o estado atual, quem exige e o que fazer:

| Cartão | Para quê |
|---|---|
| **Modo anti-cheat** | Bloqueia ajustes que fazem o Vanguard (Valorant, LoL) ou o FACEIT recusarem o PC e avisa se algum já foi aplicado. |
| **Windows 11** | Diz se o PC atende aos requisitos. |
| **TPM 2.0** e **Secure Boot** | Exigidos pelo Vanguard e pelo Windows 11. Botão para reiniciar direto na BIOS. |
| **Virtualização (SVM / VT-x)** | Necessária para WSL, emuladores e alguns anti-cheats. |
| **Integridade de Memória** | Liga e desliga, com desfazer. |
| **IOMMU** | Exigido pelo FACEIT em alguns PCs. |

## 15. Avançado (cuidado)

Opções que **reduzem a segurança** ou removem partes do Windows. Tudo começa desligado e cada item mostra o risco real.

- **Defender, Firewall, SmartScreen, UAC, Spectre/Meltdown, atualizações automáticas:** só se você souber o que está fazendo.
- **Remover o Microsoft Edge:** usa o desinstalador oficial e bloqueia a reinstalação. Você escolhe manter ou remover o WebView2. Recomendado: manter.
- **Modo Gamer Extremo:** deixa o Windows no mínimo para jogos. Mostra antes tudo o que vai parar de funcionar, exige ponto de restauração e tem **Desfazer Modo Extremo**.

A verificação de problemas não trata como problema o que você escolheu aqui.

## 16. Onde ficam os arquivos

| Caminho | Conteúdo |
|---|---|
| `%ProgramData%\AstraCleaner\state.json` | Estado anterior de cada ajuste (usado no Desfazer) |
| `%ProgramData%\AstraCleaner\logs\` | Um log por dia |
| `%ProgramData%\AstraCleaner\bin\` | Cópia protegida usada pela manutenção agendada |
| `%ProgramData%\AstraCleaner\tools\` | NVIDIA Profile Inspector |
| `%ProgramData%\AstraCleaner\quarentena\` | Arquivos estranhos achados na pasta de dados |

Só administradores podem escrever nessa pasta.

## 17. Resolvendo problemas

| Problema | Solução |
|---|---|
| A janela não abre | Rode pelo `.bat`. Confira se o arquivo foi desbloqueado (Propriedades > Desbloquear). |
| "A execução de scripts foi desabilitada" | Use o `.bat` ou o comando com `-ExecutionPolicy Bypass` do README. |
| O antivírus apagou o arquivo | Confira o SHA-256 com o da release e adicione uma exceção para a pasta. |
| Algo parou depois de um ajuste | **Desfazer mudanças** > desfaça o item. Se o Windows não abrir, use o ponto de restauração (`rstrui`). |
| Download recusado por assinatura | O arquivo não veio do fabricante esperado. Tente de novo mais tarde ou baixe pelo site oficial. |
| winget não funciona | **Meus programas** > **Reparar winget**. Ele instala direto do GitHub da Microsoft. |

Não resolveu? Abra uma [issue](../../../issues/new/choose) com o log do dia em `%ProgramData%\AstraCleaner\logs`.
