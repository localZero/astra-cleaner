<div align="center">

<img src="assets/banner.svg" alt="Astra Cleaner Optimizations" width="100%">

<br>

[![Versão](https://img.shields.io/badge/versão-1.8.0-fafafa?style=for-the-badge&labelColor=18181b)](CHANGELOG.md)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-fafafa?style=for-the-badge&labelColor=18181b&logo=windows&logoColor=white)](#requisitos)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1-fafafa?style=for-the-badge&labelColor=18181b&logo=powershell&logoColor=white)](#para-desenvolvedores)
[![Licença](https://img.shields.io/badge/licença-MIT-fafafa?style=for-the-badge&labelColor=18181b)](LICENSE)

### [⬇ Baixar a última versão](../../releases/latest)

[Guia de uso](docs/GUIA.md) · [Novidades](CHANGELOG.md) · [Segurança](SECURITY.md) · [Contribuir](CONTRIBUTING.md)

Em parceria com **[Astra Screenshare](https://astrascreenshare.com/)**

</div>

---

## O que é

O **Astra Cleaner** é um otimizador gratuito e de código aberto para Windows. Ele deixa o PC mais rápido, libera espaço e prepara o Windows para jogos, explicando cada passo em português simples.

Você abre, otimiza e fecha. Ele não fica rodando em segundo plano, não instala serviço e não manda nenhum dado para fora do seu PC.

<table>
<tr>
<td width="33%" valign="top">

**↺ Desfazer de verdade**

Antes de mudar qualquer coisa, o Astra guarda como estava no **seu** PC. Desfazer volta exatamente para lá, e não para um "padrão" genérico.

</td>
<td width="33%" valign="top">

**◎ Tudo explicado**

Cada ajuste mostra o que faz, o impacto, o risco e se precisa reiniciar. Nada fica escondido atrás de nomes técnicos.

</td>
<td width="33%" valign="top">

**▣ Código aberto**

É um script em texto puro. Dá para ler tudo antes de rodar como administrador.

</td>
</tr>
</table>

<p align="center">
  <img src="docs/screenshots/inicio.png" alt="Início: nota do PC e por onde começar" width="100%">
</p>
<p align="center">
  <img src="docs/screenshots/ferramentas.png" alt="Ferramentas" width="49%">
  <img src="docs/screenshots/downloads.png" alt="Baixar programas" width="49%">
</p>

## Começar em 1 minuto

1. Baixe o **`AstraCleaner-vX.Y.Z.zip`** na página de [Releases](../../releases/latest).
2. Extraia numa pasta sua, por exemplo `C:\AstraCleaner`.
3. Clique duas vezes em **`Run-AstraCleaner.bat`** e aceite o pedido de administrador.
4. No **Início**, siga os 3 passos de "Por onde começar".

> [!TIP]
> Não achou alguma coisa? Aperte **Ctrl+K** (ou clique em **Buscar** no topo) e digite o que quer fazer: `fps`, `limpar`, `minecraft`, `desinstalar`...

> [!TIP]
> Se o Windows bloquear o arquivo baixado: botão direito no `.zip` > **Propriedades** > marque **Desbloquear** > OK. Depois extraia.

<details>
<summary><b>Prefere abrir pelo PowerShell?</b></summary>

Abra o PowerShell **como administrador** na pasta e rode:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File .\AstraCleaner.ps1
```

`-ExecutionPolicy Bypass` vale só para essa execução. A configuração do seu PC não muda.

</details>

<details>
<summary><b>Como conferir se o arquivo é original</b></summary>

Cada release traz um `SHA256SUMS.txt`. No PowerShell:

```powershell
Get-FileHash .\AstraCleaner.ps1 -Algorithm SHA256
```

O código tem que ser igual ao do `SHA256SUMS.txt` da release.

</details>

## O que ele faz

O menu vai do mais simples ao mais avançado. O passo a passo de cada página está no **[Guia de uso](docs/GUIA.md)**.

### ⚡ Deixar o PC mais rápido

| Página | Para quê |
|---|---|
| **Verificar problemas** | Diagnóstico completo com nota do PC. Acha o que está errado, inclusive configurações ruins deixadas por outros otimizadores, e corrige com 1 clique. |
| **Jogos: FPS e lag** | Botão **Deixar tudo pronto para jogar**. Também confere RAM sem XMP/EXPO, monitor abaixo dos Hz, PCIe, perfil NVIDIA de baixa latência, modo MSI, rede, USB, áudio, timer, Discord, Steam e configurações dentro dos jogos. |
| **Ajustes do Windows** | Mais de 90 ajustes de desempenho, privacidade, interface e rede, cada um com um interruptor. |
| **Limpar espaço** | Mostra o tamanho antes de apagar: temporários, Windows Update, miniaturas, navegadores, shaders e lixeira. |
| **Programas ao ligar** | O que abre com o Windows e quanto cada um atrasa o boot. |

### 📦 Programas

| Página | Para quê |
|---|---|
| **Meus programas** | Atualizar tudo, desinstalar sem deixar restos e remover apps que vêm com o Windows. |
| **Baixar programas** | Drivers, Visual C++, DirectX, jogos e ferramentas. Só instala se a assinatura digital do fabricante for válida. |

### 🔧 Acompanhar e consertar

| Página | Para quê |
|---|---|
| **O que está pesando** | Programas que mais usam CPU, RAM, disco e rede, ao vivo. |
| **Ferramentas** | Consertar o Windows e a internet, teste de DNS, saúde dos discos, duplicados, drivers antigos, backup de drivers, kit pós-formatação e manutenção semanal. |
| **FIXS** | Consertos prontos para jogos. Primeiro: **Minecraft Bedrock** (Gaming Services, Xbox Identity Provider, Store, GameInput, Visual C++, serviços, bloqueios no hosts e relógio). |
| **Desfazer mudanças** | Tudo o que foi aplicado, com desfazer item por item. |

### ⚠ Avançado

| Página | Para quê |
|---|---|
| **Compatibilidade** | Anti-cheat (Vanguard, FACEIT), Windows 11, TPM, Secure Boot, virtualização e Integridade de Memória. |
| **Avançado (cuidado)** | Opções que reduzem a segurança ou removem partes do Windows, como Modo Gamer Extremo e remover o Edge. Todas vêm desligadas, com o risco explicado e ponto de restauração obrigatório. |

## Requisitos

| | |
|---|---|
| **Sistema** | Windows 10 (1809+) ou Windows 11, 64 bits |
| **PowerShell** | 5.1, que já vem no Windows |
| **Permissão** | Conta de administrador |
| **Internet** | Só para baixar programas, drivers e o winget |

## Como o desfazer funciona

```text
Aplicar ajuste ──► guarda o valor atual em %ProgramData%\AstraCleaner\state.json ──► muda
Desfazer      ──► lê o valor guardado ──► volta exatamente como era (ou apaga, se não existia)
```

- Funciona para registro, serviços, tarefas agendadas, plano de energia e ajustes especiais (NVIDIA, prioridade por jogo, dispositivos, Discord, Fortnite, DNS).
- Antes de aplicar, o Astra oferece um **ponto de restauração** do Windows. Deixe marcado.
- **Não têm desfazer:** arquivos apagados na limpeza e apps do Windows removidos (esses voltam pela Microsoft Store).

## Segurança e privacidade

- **Zero telemetria.** Nada sai do seu PC, exceto os downloads que você pedir.
- **Downloads conferidos.** Só instala com assinatura digital válida do fabricante ou SHA-256 da Microsoft (winget).
- **Pasta de dados trancada.** Só administradores escrevem em `%ProgramData%\AstraCleaner`, o que impede que outro usuário ou programa use o Astra para ganhar acesso de administrador.
- **Opções perigosas separadas.** Ficam na área Avançado, desligadas, com aviso.

Achou uma falha? Siga o [SECURITY.md](SECURITY.md) e não abra issue pública.

## Perguntas frequentes

<details>
<summary><b>O antivírus acusou o arquivo. É vírus?</b></summary>

Scripts que mexem no registro e em serviços às vezes são marcados por engano. O código é aberto: leia, confira o SHA-256 com o da release ou envie para o [VirusTotal](https://www.virustotal.com/).

</details>

<details>
<summary><b>Preciso deixar o Astra aberto enquanto jogo?</b></summary>

Não. Tudo o que ele muda fica salvo no Windows. Abra, otimize e feche.

</details>

<details>
<summary><b>Funciona com Valorant, LoL e FACEIT?</b></summary>

Sim. Ligue o **modo anti-cheat** em **Compatibilidade**. Ele bloqueia os ajustes que fazem esses anti-cheats recusarem o PC.

</details>

<details>
<summary><b>Vou formatar o PC. Perco tudo?</b></summary>

Antes de formatar, use **Ferramentas > Kit pós-formatação**. Ele salva programas, ajustes e drivers num arquivo `.astrakit`. Depois de formatar, abra o Astra e use **Usar kit**.

</details>

<details>
<summary><b>Deu problema depois de um ajuste. E agora?</b></summary>

1. Abra **Desfazer mudanças** e desfaça o item. Se não lembrar qual foi, desfaça tudo.
2. Se o Windows nem abrir direito, use o **ponto de restauração**: Win + R > `rstrui` > escolha o ponto "Astra Cleaner".
3. Abra uma [issue](../../issues/new/choose) com o log de `%ProgramData%\AstraCleaner\logs`.

</details>

<details>
<summary><b>Como removo o Astra?</b></summary>

Desfaça o que quiser em **Desfazer mudanças**, desligue a manutenção agendada (se ligou) e apague a pasta do programa e `%ProgramData%\AstraCleaner`.

</details>

## Parceiro

<table>
<tr>
<td>

**[Astra Screenshare](https://astrascreenshare.com/)** é um app gratuito para compartilhar a sua tela ao vivo com os amigos, em segundos. Funciona no Windows, no Android e no navegador.

**[→ astrascreenshare.com](https://astrascreenshare.com/)**

</td>
</tr>
</table>

## Para desenvolvedores

<details>
<summary><b>Estrutura do projeto</b></summary>

```text
assets/                    logo e banner
config/tweaks.json         definição dos ajustes e correções
docs/                      guia de uso e lista de publicação
src/Header.ps1             cabeçalho e parâmetros (-Maintenance)
src/Main.ps1               checagem de administrador, proteção da pasta de dados e início
src/core/Logging.ps1       log, pasta de dados protegida e pastas seguras
src/core/Registry.ps1      registro via .NET (visão 64 bits)
src/core/System.ps1        serviços, tarefas, energia, ponto de restauração
src/core/Tweaks.ps1        snapshot, aplicar, desfazer e status
src/core/Cleanup.ps1       análise e limpeza
src/core/Diagnostics.ps1   diagnóstico e recomendações
src/core/Startup.ps1       programas ao ligar
src/core/Tools.ps1         reparos (DISM, SFC, rede, DNS)
src/core/Events.ps1        desligamentos inesperados e telas azuis
src/core/Autoruns.ps1      inicialização avançada
src/core/Apps.ps1          winget, apps do Windows, desinstalação
src/core/Bench.ps1         teste antes/depois e temperaturas
src/core/Downloads.ps1     central de downloads
src/core/Maint.ps1         manutenção agendada, DNS, drivers, kit
src/core/Extra.ps1         Modo Gamer Extremo e remoção do Edge
src/core/Game*.ps1         jogos: NVIDIA, MSI, rede, áudio, USB, discos, anti-cheat
src/ui/MainWindow.xaml     interface WPF
src/ui/Gui*.ps1            lógica da interface (tarefas em runspace separado)
build.ps1                  junta tudo em dist/AstraCleaner.ps1
dist/Run-AstraCleaner.bat  abre o script como administrador
```

</details>

<details>
<summary><b>Gerar o arquivo final</b></summary>

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

O resultado é `dist/AstraCleaner.ps1`, um arquivo único com a interface, o `tweaks.json` e todo o código.

</details>

<details>
<summary><b>Adicionar um ajuste</b></summary>

Acrescente um objeto em `config/tweaks.json` e rode o `build.ps1`. O motor cuida do snapshot e do desfazer sozinho.

```json
{
  "id": "meu-ajuste", "name": "Nome visível", "category": "Desempenho",
  "description": "O que faz, em português simples", "impact": "Médio", "risk": "Baixo", "reboot": false,
  "presets": ["recomendado"],
  "registry": [ { "path": "HKCU\\Software\\...", "name": "Valor", "type": "DWord", "value": 0 } ],
  "services": [ { "name": "NomeDoServico", "startup": "Manual" } ],
  "tasks":    [ { "path": "\\Microsoft\\Windows\\...\\", "name": "NomeDaTarefa" } ]
}
```

Tipos de registro: `DWord`, `QWord`, `String`, `ExpandString`, `MultiString`, `Binary` (base64). Início de serviço: `Automatic`, `AutomaticDelayed`, `Manual`, `Disabled`.

</details>

<details>
<summary><b>Publicar uma versão</b></summary>

1. Mude o número em `VERSION` e escreva a seção nova no `CHANGELOG.md`.
2. Crie e envie a tag: `git tag v1.8.0 && git push --tags`.
3. O GitHub Actions gera o `.zip`, o `SHA256SUMS.txt` e a release com as notas do changelog.

</details>

<details>
<summary><b>Por que PowerShell e não um .exe</b></summary>

Já vem em todo Windows, acessa registro, serviços e DISM de forma nativa, e o código continua legível por quem vai rodar como administrador. Um `.exe` feito a partir de script costuma ser bloqueado por antivírus e esconde o código. Se o projeto crescer, o núcleo pode migrar para C# mantendo o `tweaks.json`.

</details>

Quer ajudar? Leia o [CONTRIBUTING.md](CONTRIBUTING.md).

## Licença e créditos

Distribuído sob a licença [MIT](LICENSE).

- Ideia geral inspirada no [WinUtil](https://github.com/ChrisTitusTech/winutil) (Chris Titus Tech). Nenhum código foi copiado.
- Remoção do Edge adaptada do UninstallEdge.ps1 de [ave9858](https://gist.github.com/ave9858) (CC0-1.0).
- Perfil NVIDIA aplicado com o [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector) (Orbmu2k).

> [!WARNING]
> O Astra Cleaner muda configurações do sistema. Ele cria pontos de restauração e guarda backups, mas o uso é por sua conta e risco.

<div align="center">
<br>
<img src="assets/logo.svg" width="56" alt="">
<br>
<sub>Feito para quem quer o PC rápido sem complicação.</sub>
</div>
