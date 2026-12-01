# Painel GOWA bilíngue — Worki Digital

O Dockerfile da Worki compila automaticamente o frontend original gowa-ui
(v1.10.0, commit a569697204efb8a5c92777cb4887c36adead4051) com o patch
`patches/gowa-ui-worki.patch`. O resultado é um HTML único, autocontido.

Em **Configurações → Idioma do painel**, ou na tela de conexão, selecione
Português (Brasil) ou English. O português é o padrão; a preferência é salva
no navegador e a troca recarrega o painel sem alterar as credenciais, as
instâncias ou as sessões do WhatsApp.

A localização inicial cobre navegação, títulos de páginas, configurações,
métricas e os principais controles de dispositivos. Alguns formulários,
mensagens de erro do servidor e textos técnicos continuam em inglês.

## Implantação no EasyPanel

- Use o repositório da Worki e a branch `main`.
- Contexto de compilação: raiz do repositório (`/`).
- Dockerfile: `docker/golang.Dockerfile`.
- Mantenha os volumes existentes de dados e a configuração do serviço.
- Reimplante para reconstruir a imagem. Não é necessário criar um fork
  separado de gowa-ui, copiar HTML manualmente ou alterar credenciais.

A imagem define `APP_UI_BUNDLED_FILE=/app/worki-ui/index.html`. O backend
carrega esse arquivo antes de qualquer cache remoto, não sobrescreve
`storages/ui/index.html` e não inicia atualizações remotas do painel quando
esse arquivo está configurado. `APP_UI_ENABLED=false` continua desabilitando
a interface. Se houver um SHA-256 antigo em `APP_UI_ASSET_SHA256`, revise
esse pin antes de implantar um novo painel. O pin continua sendo validado.

Fora do Docker, sem `APP_UI_BUNDLED_FILE`, o comportamento original de
download/cache do GOWA permanece disponível.

## Desenvolvimento e validação

Em um clone limpo de gowa-ui:

```sh
git checkout a569697204efb8a5c92777cb4887c36adead4051
git apply /caminho/para/go-whatsapp-web-multidevice/patches/gowa-ui-worki.patch
npm ci
npm run typecheck
npm run lint
npm run test
npm run build
```

O artefato é `dist/index.html`. Para desenvolvimento local do backend,
pode-se configurar `APP_UI_BUNDLED_FILE` com o caminho absoluto desse HTML.

O script PowerShell original `scripts/gowa-ui-ptbr.ps1` é histórico; ele
não é necessário para a nova compilação bilíngue e não deve ser aplicado
sobre o patch.

A implementação não altera os contratos de REST, MCP e webhooks, nem as
dependências Go ou a versão do backend. Para atualizar a UI no futuro, revise
o commit fixado e regenere o patch contra a nova versão, com os testes.
