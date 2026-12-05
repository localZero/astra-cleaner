# Política de segurança

O Astra Cleaner roda como administrador e mexe no registro, em serviços e em drivers. Por isso falhas de segurança são levadas a sério.

## Versões com suporte

| Versão | Suporte |
|---|---|
| 1.7.x | ✅ |
| < 1.7 | ❌ (atualize: a 1.7.0 corrigiu falhas de elevação de privilégio) |

## Como relatar uma falha

**Não abra uma issue pública.** Use o botão **Report a vulnerability** na aba **Security** do repositório (GitHub Private Vulnerability Reporting).

Inclua:
- versão do Astra e do Windows;
- o que um atacante consegue fazer e com qual permissão ele começa (usuário comum, outro usuário do PC, rede);
- passo a passo para reproduzir.

Respondemos em até 7 dias e publicamos a correção com crédito para quem relatou (se quiser).

## Modelo de ameaça

O Astra considera como atacante:
- um **usuário comum do mesmo PC** (sem admin) tentando ganhar acesso de administrador pelo Astra;
- um **programa sem permissão de admin** rodando na sua conta tentando o mesmo;
- alguém na **rede** tentando trocar um download.

Fora do escopo: quem já é administrador (ele já pode tudo) e mudanças que você aplicou de propósito na área **Avançado (cuidado)**, que reduzem a segurança do Windows e avisam disso.

## Proteções existentes

| Risco | Proteção |
|---|---|
| Usuário comum planta um `state.json` falso e o Desfazer grava o registro como admin | `%ProgramData%\AstraCleaner` só aceita escrita de Administradores e SYSTEM. Arquivos com dono desconhecido vão para `quarentena\`; junctions e symlinks são removidos. |
| Trocar o script usado pela manutenção agendada (roda como admin) | A tarefa usa uma cópia em `%ProgramData%\AstraCleaner\bin`, protegida e atualizada a cada abertura. |
| Trocar o instalador entre a checagem e a execução | Downloads ficam em `%ProgramData%\AstraCleaner\tmp`, protegida. |
| Download adulterado | Direto do fabricante: assinatura Authenticode conferida, com o nome do assinador esperado. winget: SHA-256 do manifesto da Microsoft. NVIDIA Profile Inspector: versão fixa + SHA-256. Tudo por HTTPS (TLS 1.2). |
| Vazamento de dados | Não há telemetria. Nada sai do PC, exceto os downloads que você pede. |

## Limitações conhecidas

- **Script sem assinatura digital.** O `.bat` usa `-ExecutionPolicy Bypass` só nessa execução. Confira o SHA-256 do arquivo com o da release antes de rodar.
- **Desinstaladores da conta do usuário** (`HKCU\...\Uninstall`) rodam como administrador quando você clica em Desinstalar. Um programa da sua conta poderia registrar um desinstalador falso. Só desinstale programas que você reconhece.
- **Downloads da Central** dependem da assinatura do fabricante; itens sem assinatura não são abertos.
