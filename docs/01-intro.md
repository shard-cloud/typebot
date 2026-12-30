## O que é este template?

**Typebot** é um montador visual de chatbots: você arrasta blocos de texto,
perguntas, condições e integrações, e publica o fluxo no seu site ou no
WhatsApp. Este template implanta o Typebot **3.21.2** na ShardCloud com um banco
**PostgreSQL** anexado.

## O que o Typebot faz?

- Editor visual de conversas, com variáveis e condições
- Integrações com webhook, n8n, Google Sheets, OpenAI, e-mail e outras
- Bots na página, em bolha ou em pop-up no seu site
- WhatsApp pela API oficial ou pela **Evolution API**
- Resultados de cada fluxo

### Fluxo básico de uso

```
Deploy do template → Entrar com o ADMIN_EMAIL (o código aparece nos logs)
                                        ↓
                        Montar o fluxo e publicar
                                        ↓
            Usar o link do bot, embutir no site ou ligar ao WhatsApp
```

## Um ou dois domínios

O Typebot tem duas partes: o **editor** e o **visualizador**, que serve os bots
publicados. No endereço grátis as duas ficam no mesmo domínio: o editor em
`https://seu-app.shardweb.app` e cada bot em
`https://seu-app.shardweb.app/nome-do-bot`.

Assim tudo funciona, **menos o botão Test do editor**: por segurança, o Typebot
só mostra a pré-visualização quando os bots têm um domínio próprio. Sem ele,
teste publicando o bot e abrindo o link. Para liberar o Test, veja **Domínio
para os bots** na [configuração](02-config.md).

## Importante: quem pode entrar

Só o `ADMIN_EMAIL` e as pessoas convidadas conseguem entrar. Mantenha assim, e
convide só quem você confia, enquanto usar um domínio só: quem tem conta pode
publicar bots com scripts próprios no mesmo domínio do editor.

## Limitações

- **Receber arquivos nos bots** precisa de um armazenamento S3.
- **Licença**: o Typebot usa a licença
  [FSL](https://github.com/baptisteArno/typebot.io/blob/main/LICENSE). Ela
  permite o uso na sua empresa, mas não oferecer o Typebot a terceiros como um
  produto que concorra com ele.

## Estrutura do projeto

```
typebot/
├── install.sh            ← Baixa e instala o Typebot (1ª vez)
├── start.sh              ← Prepara o banco e inicia tudo
├── router.js             ← Divide a porta 80 entre o editor e o visualizador
├── mail-to-logs.js       ← Mostra o código de login nos logs enquanto não há SMTP
├── .shardcloud           ← Config de deploy da ShardCloud
└── docs/
    ├── _manifest.json
    ├── 01-intro.md       ← Esta página
    └── 02-config.md      ← Configuração
```

## Próximos passos

1. **[Configurar o app](02-config.md)**: primeiro login, e-mail, domínio dos bots
   e WhatsApp
