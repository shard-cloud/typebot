## Pré-requisitos

- Uma **conta na ShardCloud** com plano para o app (**1,5 GB**) e o banco
  (**1 GB**)

## 1. Deploy do template

Um banco **PostgreSQL** é criado junto e ligado ao app pela variável `DATABASE`.

| Variável       | Descrição                                                                 |
| -------------- | ------------------------------------------------------------------------- |
| `ADMIN_EMAIL`  | O seu e-mail. É quem pode entrar; para mais de um, separe por vírgula     |
| `NEXTAUTH_URL` | Já vem como `{DOMAIN}`, preenchida com a URL pública do app. Se o editor usar um domínio próprio, troque por ele (com `https://`) e reinicie |

A chave que protege as credenciais salvas (`ENCRYPTION_SECRET`) é gerada na
primeira inicialização e guardada em `/app/data`.

## 2. Primeira inicialização e login

No primeiro start o app baixa o Typebot (cerca de 270 MB) e cria as tabelas no
banco. Leva alguns minutos e só acontece uma vez.

O Typebot não usa senha: ele envia um código por e-mail. Enquanto não houver um
servidor SMTP configurado, **o código aparece nos logs do app**:

1. Abra a URL do app e informe o `ADMIN_EMAIL`
2. Nos logs, procure `Typebot login code for ...` e digite os 6 números

Cada endereço IP pode pedir um código por minuto.

## 3. E-mail

Necessário para convidar outras pessoas. Você pode usar uma caixa de e-mail da
ShardCloud (os dados estão na página da caixa) ou outro provedor:

| Variável                | Exemplo                         |
| ----------------------- | ------------------------------- |
| `SMTP_HOST`             | Servidor SMTP                   |
| `SMTP_PORT`             | `465` ou `587`                  |
| `SMTP_USERNAME`         | `bots@seudominio.com`           |
| `SMTP_PASSWORD`         | Senha da caixa                  |
| `NEXT_PUBLIC_SMTP_FROM` | `Typebot <bots@seudominio.com>` |

Para a porta 465, adicione `SMTP_SECURE=true`. Reinicie o app depois de alterar.

## 4. Domínio para os bots (libera o botão Test)

1. Na página do app, adicione um domínio próprio, por exemplo
   `bot.seudominio.com`
2. Defina a variável `NEXT_PUBLIC_VIEWER_URL=https://bot.seudominio.com`
3. Reinicie o app

O editor continua no endereço de antes, e os bots passam a responder só no
domínio novo.

## 5. WhatsApp pela Evolution API

1. No app da Evolution API, defina `TYPEBOT_ENABLED=true` e
   `TYPEBOT_API_VERSION=latest`, e reinicie
2. Publique o bot e copie o final do link dele (o ID público)
3. Ligue a instância:

```bash
curl -X POST https://SUA-EVOLUTION.shardweb.app/typebot/create/minha-instancia \
  -H "apikey: SUA_AUTHENTICATION_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "enabled": true,
    "url": "https://SEU-TYPEBOT.shardweb.app",
    "typebot": "ID_PUBLICO_DO_BOT",
    "triggerType": "all"
  }'
```

Em `url`, use o domínio dos bots, se você configurou um. Com
`"triggerType": "all"` o bot responde a toda conversa; para responder só a uma
palavra, use `"keyword"` com `"triggerOperator": "equals"` e
`"triggerValue": "oi"`.

## 6. Opcionais

- **Receber arquivos**: `S3_ENDPOINT`, `S3_BUCKET`, `S3_ACCESS_KEY` e
  `S3_SECRET_KEY`
- **Login com Google ou GitHub** e outras opções: veja a
  [lista de variáveis](https://docs.typebot.com/self-hosting/configuration)

## 7. Backup e atualização

- Faça backup **do banco** (fluxos e resultados) e **do app** (`/app/data` tem a
  chave das credenciais: sem ela, as integrações salvas precisam ser refeitas).
- Novas versões chegam como novas versões do template. Para trocar por conta
  própria, altere a versão e os códigos no `install.sh` (os comentários explicam)
  e reinicie. Faça os dois backups antes.

## Referências

- [Documentação oficial do Typebot](https://docs.typebot.com)
- [Repositório original](https://github.com/baptisteArno/typebot.io)
