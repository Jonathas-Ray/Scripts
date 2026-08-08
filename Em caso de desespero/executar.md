# Em caso de desespero — instalar o Claude Code

Instala o Claude Code (este assistente) direto na máquina onde você está
configurando o Puppy, pra ter ajuda interativa ali mesmo no terminal, em
vez de só copiar/colar comandos daqui.

## Por que é um script separado dos outros

Os outros scripts instalam coisas que **devem** ficar na ISO final
(backup automático, Synaptic). Este é o oposto: o Claude Code (programa
+ seu login) **não pode** ir pra dentro da ISO — mesma lógica do login
do Google Drive. Por isso fica isolado, num script com nome que não
confunde com "programas pra manter".

## Rodar

```sh
sh "Em caso de desespero.sh"
```

Isso instala o Claude Code (instalador nativo, sem precisar de Node.js)
e já abre o login.

## Antes de gerar a ISO

**Remova isso antes de remasterizar.** Rode:

```sh
sh "limpar-apos-gerar-iso.sh"
```

(pasta `Puppy Remaster Limpo/`) — já cobre remover o programa e as
credenciais salvas em `~/.claude`.
