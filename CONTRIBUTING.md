# Como contribuir

Obrigado por ajudar! Algumas regras simples:

1. **Abra uma issue antes** de mudanças grandes, para combinarmos a ideia.
2. **Tudo precisa de desfazer.** Uma otimização nova entra pelo `config/tweaks.json` (o motor já guarda e restaura o estado) ou, se for especial, precisa salvar o estado anterior e ter o caminho de volta.
3. **Explique em português simples** o que o ajuste faz, o impacto e o risco. Fontes (documentação da Microsoft, testes) ajudam muito.
4. **Nada de código copiado** de projetos com licença incompatível com MIT.
5. **Teste no Windows 10 e no 11**, como administrador, e rode o `build.ps1` (ele checa a sintaxe).
6. Dentro de funções que rodam em segundo plano (runspace), não use variáveis `$Script:`: elas não existem lá. Use valores fixos ou parâmetros.

## Gerar e testar

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -STA -File .\dist\AstraCleaner.ps1
```

Logs: `%ProgramData%\AstraCleaner\logs`.
