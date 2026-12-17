# Fork geriel/sure

Instância pessoal do [Sure](https://github.com/we-promise/sure) em https://peleca.com.br (vm01, Coolify, projeto Geriel Company). O endereço antigo, https://financas.avantrix.com.br, foi desligado em 17/12/2026.

## Branches

- `producao` (padrão): o que roda no servidor. Partiu da versão estável `v2026.11.30` do original. Ajustes próprios entram aqui.
- `main`: espelho do original (`we-promise/sure`). Atualize pelo botão **Sync fork** do GitHub ou com `git fetch upstream && git push origin upstream/main:main`.

## Publicar uma versão

1. `git push` na `producao`. O workflow **Imagem (geriel)** (`.github/workflows/geriel-imagem.yml`) roda o rubocop e a suíte unitária completa (cerca de 20 mil testes, em duas partes). Só se tudo passar ele monta a imagem no GitHub e publica `ghcr.io/geriel/sure:sha-<commit>`. Teste vermelho = imagem não sai, e a versão no ar continua. A imagem não é montada no servidor porque a CPU da vm01 não tem AVX2.
   - Para mudanças maiores, trabalhe numa branch e rode o workflow nela (`gh workflow run geriel-imagem.yml --ref <branch>`); com tudo verde, avance a `producao` (`git merge --ff-only`).
2. Com o workflow verde: `ssh -t vm01 'sudo /opt/plataforma/app-sure.sh instalar --redeploy'`. O script usa a imagem do último commit da `producao`, sobe e roda os testes.

As migrações do banco rodam sozinhas quando o `web` sobe (`bin/docker-entrypoint`). Por isso, não volte para uma versão anterior sem restaurar o backup do banco.

## Ajustes próprios do fork

| Commit | O quê | No original |
|---|---|---|
| `871596d` | Workflow **Imagem (geriel)** e este arquivo | Não se aplica |
| `dd90d8a` | Aba **Google Gemini** no seletor de provedor de IA (Auto-hospedagem). Preenche o endpoint compatível do Google e um modelo; é um atalho do provedor compatível com a OpenAI, não um provedor novo | Proposto como contribuição (branch `feat/gemini-provider-tab`) |
| `4aeb846` | Novo visual: cores e fonte próprias (`design/tokens/sure.tokens.json`), menu lateral que pode ser escondido, contas à direita, barra inferior no celular e tela inicial com o plano do mês (`Budget::MonthPlan`), cartão de patrimônio líquido e anel de composição. Nenhuma migração: as escolhas de esconder ficam em `users.preferences`. Os gráficos antigos continuam em **Análises**, na própria tela inicial; "Patrimônio líquido" e "Saídas" começam escondidos lá porque já aparecem no topo, e voltam em **Personalizar** | Não proposto |
| `0a85a1f` | Marca **Peleca**: logo (`shared/_brand_logo`: o P sozinho e o logo inteiro, azul #0D459D com barras ciano no tema claro e branco no escuro; "eleca" é Figtree Bold), paleta nos tokens (tinta #0D172A, azul #2563EB, cinzas ardósia), ícones do app, favicon e página offline. O nome vem de `PRODUCT_NAME=Peleca` (definido no `app-sure.sh` da vm01); as traduções pt-BR dizem Peleca, o inglês e o código seguem Sure. O rodapé credita o Sure (AGPL-3.0) e aponta para o código do fork | Não proposto |
| `dee458c` | Telas de **entrada** (entrar, criar conta, recuperar senha, verificação em duas etapas, OIDC): logo com "Finanças Pessoais" (`layouts.auth.tagline`), cartão centralizado e, ao fundo, 12 pilhas de moedas, uma por mês, com o mês atual na cor da marca (`layouts/shared/_coin_horizon`, `coin_horizon_controller.js`). As pilhas são desenho fixo, não dados. O `header_title` das páginas vira o título do cartão | Não proposto |
| `38245b4`, `f4013d9` | As telas de entrada ficam sempre no tema claro (`forced_theme` do `layouts/shared/_htmldoc`); o tema escuro vale depois de entrar. O crédito ao Sure (AGPL-3.0) com o link do código saiu delas e fica no fim do menu de Configurações (`layouts/shared/_source_credit`). Nelas o rodapé mostra só os links de privacidade e termos, quando configurados | Não proposto |

Ao trazer uma versão nova do original, confira se ela já inclui algum desses ajustes; se incluir, fique com a versão do original no conflito.

## Trazer novidades do original

Prefira as versões estáveis (tags `vAAAA.M.D` sem sufixo):

```bash
git fetch upstream --tags
git switch producao
git merge v2026.12.X        # a tag estável nova
git push
```

Os workflows do original ficam desativados no fork. Só o **Imagem (geriel)** roda.

Operação, segredos e endereços: repositório `geriel-infra`, `vm01/ACESSOS.md` (seção Sure).
