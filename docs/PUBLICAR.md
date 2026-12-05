# Como publicar no GitHub

O repositório já está pronto: README, guia de uso, changelog, política de segurança, modelos de issue e PR, e duas automações do GitHub Actions:

- **Checagem** (`ci.yml`): a cada push, gera o arquivo final, checa a sintaxe, o `tweaks.json`, a interface e roda o PSScriptAnalyzer.
- **Release** (`release.yml`): ao enviar uma tag `v*`, gera o `AstraCleaner-vX.Y.Z.zip`, o `SHA256SUMS.txt` e publica a release com as notas do changelog.

## Primeira publicação (passo a passo)

1. Crie um repositório **público** no GitHub (ex.: `astra-cleaner`), sem README.
2. Na pasta do projeto:
   ```powershell
   git init
   git add .
   git commit -m "Astra Cleaner v1.7.1"
   git branch -M main
   git remote add origin https://github.com/SEU-USUARIO/astra-cleaner.git
   git push -u origin main
   ```
   Os `codigo-fonte-*.zip` antigos da pasta `dist` ficam de fora sozinhos (`.gitignore`).
3. As capturas de tela já estão em `docs/screenshots/` (Início, Ferramentas e Baixar programas). Para trocar, substitua os arquivos com o mesmo nome.
4. Em **Settings > Code security**, ligue **Private vulnerability reporting**.
5. Em **About** (engrenagem na página do repositório), coloque a descrição, o site `https://astrascreenshare.com/` se quiser, e os topics: `windows` `optimizer` `gaming` `fps` `powershell` `wpf` `debloat` `portuguese`.
6. Publique a primeira versão:
   ```powershell
   git tag v1.7.1
   git push --tags
   ```
   Em 2 a 3 minutos a release aparece em **Releases**.

## Capturas de tela

Para trocar ou adicionar, abra o Astra maximizado e tire com **Win + Shift + S**, só a janela. Os arquivos usados no README são `docs/screenshots/inicio.png`, `ferramentas.png` e `downloads.png`.

## Por que não .exe

Um `.exe` feito a partir de script (PS2EXE e parecidos) é a forma mais rápida de o antivírus e o SmartScreen bloquearem o programa, porque muito malware usa esse mesmo empacotamento. Ele também esconde o código, que é justamente o que dá confiança num programa que roda como administrador.

Por isso a release é um **zip com o script, o `.bat` e o SHA-256**. Se no futuro quiser um `.exe`, o caminho certo é:
1. reescrever o lançador em C# (um `.exe` pequeno que só abre o script);
2. **assinar** o `.exe` e o `.ps1` com certificado de assinatura de código. Projetos open source conseguem grátis pelo [SignPath Foundation](https://signpath.org/), ou pago pela Certum Open Source (cerca de 30 euros por ano).

## Antes de cada versão nova

- [ ] Mudar o número em `VERSION`
- [ ] Escrever a seção nova no `CHANGELOG.md` (`## [X.Y.Z]`)
- [ ] Atualizar o selo de versão no topo do README
- [ ] Testar no Windows 10 e no 11: aplicar, desfazer, limpar e abrir cada página
- [ ] `git tag vX.Y.Z && git push --tags`
- [ ] Enviar o `.ps1` da release ao [VirusTotal](https://www.virustotal.com/) e colar o link nas notas

## Parceria

Combine com a equipe da Astra Screenshare o texto da seção **Parceiro** do README e, se quiserem, um logo e um link de volta no site deles.
