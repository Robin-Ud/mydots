# mydots

Meus dotfiles do Fedora com niri + Noctalia, iguais no note e no PC. Cada pasta é um pacote do
[GNU Stow](https://www.gnu.org/software/stow/): dentro dela fica a árvore como ela
aparece na home, e o `stow` cria os symlinks.

```bash
git clone https://github.com/Robin-Ud/mydots ~/.mydots
cd ~/.mydots
stow niri kitty vscode   # só os pacotes que quiser
stow -R niri             # refaz os links depois de criar arquivo novo no pacote
```

A edição é sempre aqui no repo, nunca em `~/.config` direto: o arquivo de lá é
só um link para cá.

## Pacotes

| Pacote | O que tem |
|---|---|
| `niri` | niri, o desktop (binds e jeito do Hyprland; detalhes abaixo) |
| `noctalia` | barra, launcher, notificações, tela de bloqueio e agente de senha (polkit) |
| `kitty` | terminal |
| `vscode` | `settings.json`, `keybindings.json` e `extensions.txt` do VS Code (abaixo) |
| `vim` | `.vimrc` do `vi`, pras edições rápidas, o plugin de tabela em `.vim/pack` e o markdown semi-renderizado em `.vim/after` |
| `tmux` | abas no TTY puro (modo viagem, ver `viagem` abaixo): `Alt+t` aba nova, `Alt+1..9` e `Alt+j`/`Alt+ç` trocam, `Alt+v` divide lado a lado (`Alt+o` alterna, `Alt+z` amplia); visual hacker verde no preto (8 cores do TTY), barra com carga, bateria e hora (`barra.sh`) |
| `bash` | `.bashrc` comentado; os scripts que ele chama ficam em `~/.config/bash/` (logo pokémon, `settempcom.sh`, grifos do Zotero) junto com os testes |
| `blesh` | config do [ble.sh](https://github.com/akinomyoga/ble.sh) (autossugestão e realce no bash) |
| `starship` | prompt |
| `fastfetch` | layout do fastfetch usado no logo pokémon do bash |
| `bk` | bookmarks de diretório no bash (`source ~/.config/bk/bk.sh`) |
| `rofi` / `rbw` | lançador e o `rofi-rbw` (senhas do Bitwarden) |
| `scripts` | executáveis em `~/.local/bin` (abaixo) |
| `mimeapps` | quem abre cada tipo de arquivo: texto no VS Code, `.md` no Obsidian (o `xdg-open` vê `.md` como texto; use `gio open`) |
| `wireplumber` | som do note: o perfil da placa segue o jack (com fone → `Headphones`, sem fone → `Speaker`; script Lua em `.local/share/wireplumber`); as saídas HDMI 2 e 3 (áudio do DisplayPort pela USB-C) ficam escondidas |
| `comandos` | "KRunner" do Super+Espaço: scripts de `~/.config/comandos` viram itens do launcher, mais busca de arquivos com o `fd` (plugin da noctalia; ver o README de lá) |
| `claude` | config, comandos e skills do Claude Code |
| `git` | `config`, `ignore` e o modelo da mensagem de commit (`commit-template`, a cola do Conventional Commits) |
| `profile` | `~/.bash_profile` e `~/.profile` (carregam o `.bashrc` e o cargo) |
| `sistema` | **não é pacote do stow**: arquivos de fora da home, instalados com `sudo install` (abaixo) |

## Pop!_OS (COSMIC)

Base mínima, sem instalar app (apps entram conforme a necessidade):

```bash
git clone https://github.com/Robin-Ud/mydots ~/.mydots
~/.mydots/setup.sh --dry-run                 # mostra o que vai fazer
~/.mydots/setup.sh --backup ~/backup.zip     # o --backup é opcional
```

Instala só `stow git curl gh unzip`, cria as pastas da home, restaura o zip dos
segredos (`.ssh` 700/600), dá stow nos pacotes que valem no COSMIC (`niri`,
`noctalia`, `rofi`, `wireplumber`, `comandos`, `pomodoro`, `mimeapps` e `sistema`
ficam de fora), faz `gh auth login` e clona os repos da conta. A pasta de cada repo
vem do `repos.tsv` do repo privado `pessoal` (nome → pasta; este repo é público,
então a lista não mora aqui); sem a linha, vai pra `~/deving/<nome>`. Teste:
`bash setup_test.sh`. Antes de formatar, `pre-formatar.sh` conduz os passos que pedem sudo ou senha
(Enter faz, espaço pula, q sai) e `backup.sh tudo` gera em `~/backup/` o `backup.zip`
(chaves ssh/gpg, add-ons do Anki, lista de apps; com senha), o `etc.zip` e o
`videosdrone.zip`; o resto vai pelo GitHub. Scripts como `att_diaria.sh` ainda chamam `dnf`; adaptar
pro apt quando precisar.

## niri

O mesmo `config.kdl` no note (Intel) e no PC (NVIDIA). Máquina nova:

```bash
git clone https://github.com/Robin-Ud/mydots ~/.mydots
~/.mydots/SetNiri.sh --dry-run   # mostra o que vai fazer
~/.mydots/SetNiri.sh             # instala pacotes, driver NVIDIA se tiver, Noctalia, stow
```

- **Por máquina:** monitor, escala e mesa digitalizadora ficam em `local.kdl`
  (fora do git, `include` opcional no fim do `config.kdl`). Modelos: `local.note.kdl`
  e `local.pc.kdl`; o `SetNiri.sh` escolhe pela bateria.
- **NVIDIA:** driver do RPM Fusion (`akmod-nvidia`) e o perfil que limita a VRAM do
  niri (`GLVidHeapReuseRatio 0`, recomendação do wiki do niri).
- **Do Hyprland:** gaps 2/6, mesma curva de animação, opacidade das inativas,
  `app.py` (Alt+letra traz o app, Alt+Shift+letra vai até ele), `vol-janela.sh`
  (Super+volume), `tablet.py` (Alt+W), `hypridle.conf` com os mesmos tempos
  (só suspende se tiver bateria). Resize pela borda funciona porque **não** tem
  `prefer-no-csd`; Super+botão direito redimensiona qualquer janela.
- **Sem master:** o niri só tem colunas. `swap.py` troca com a coluna do lado
  levando a largura junto com o lado, `solo.py` deixa janela sozinha em 100%,
  `scratch.py` é o scratchpad.
- **Barra mínima:** a noctalia tem a barra principal (inteligente, esconde sozinha)
  e a `relogio` (só hora e bateria, na camada top, então a principal cobre ela
  quando aparece). `relogio.py` sobe a `relogio` pra overlay quando a janela
  ativa está em tela cheia (Mod+F ou a do site), pra ela não sumir atrás, e
  esconde quando essa janela é vídeo (YouTube, Meet, PiP...), por monitor. O ajuste de largura do HDMI está em `[bar.relogio.monitor.*]`.
- **Cola de atalhos:** Super+/ (o essencial) e Super+Shift+/ (tudo, com busca e
  clique pra rodar), montada dos `hotkey-overlay-title` pelo `cola.py`. O botão
  Socorro abre o Claude Code de guia pra visitas (`socorro.md`).
- **Duas telas:** Super+Ctrl+P troca o conteúdo do note com o do monitor
  (`telas.py`, o swapactiveworkspaces do Hyprland).
- **Abas no kitty:** Super+Shift+Enter abre aba no kitty focado (na mesma pasta),
  Super+Shift+R renomeia; `aba.py`, pelo socket do `listen_on`.
- Testes: `python3 <script>_test.py` em `niri/.config/niri` e `bash SetNiri_test.sh`.

## Editor: VS Code + vi

Projeto ou pasta abre no VS Code (`code .`); arquivo solto, commit e config
rápida vão no `vi` (`$EDITOR`). O nvim foi aposentado em nov/2026.

- **Mesmos dedos nos dois:** movimento em `jklç`, `h`/`H` abre linha embaixo/em
  cima sem sair do modo normal, `Espaço+w` salva. No VS Code isso vem da extensão
  Vim; `Alt+M` salva e roda o arquivo com o `tcd` no terminal integrado.
- **Split no vi:** `:vsp arquivo` (lado a lado) ou `:sp arquivo`; `Ctrl+w` e
  `jklç` vai pra janela daquele lado, `Ctrl+w w` alterna.
- **Clipboard:** nenhum vim do Fedora tem `+clipboard`, então o `.vimrc` faz por
  `wl-copy`/`wl-paste`: `y` vai pro clipboard e `p` cola o último Ctrl+C de outro
  app (se não teve Ctrl+C novo, cola o registro normal e o `ddp` segue valendo).
  Precisa do `vim-enhanced` (`sudo dnf install vim-enhanced`; o Fedora já faz
  `alias vi=vim`). O `vi` mínimo pula esse bloco e fica só com `Espaço+y`.
- **Tabela em markdown:** [vim-table-mode](https://github.com/dhruvasagar/vim-table-mode)
  (MIT) copiado em `vim/.vim/pack/plugins/start/`, sem gerenciador de plugin.
  `\tm` liga/desliga: cada `|` digitado realinha as colunas e `||` no começo da
  linha vira o separador `|---|`. Com ele desligado: `\tr` realinha a tabela do
  cursor, `\tt` transforma CSV selecionado em tabela; `:h table-mode` pro resto.
  Versão copiada: commit `bb02530` (2025-11-22). Pra atualizar, clone de novo e
  copie `autoload doc ftplugin plugin` por cima, depois
  `vim -c 'helptags vim/.vim/pack/plugins/start/vim-table-mode/doc' -c q`.
- **Vault de notas (Obsidian de terminal):** em `.md` dentro de pasta com `.zk/`
  (o `~/obsidian`), `Enter` segue o `[[link]]` (`Ctrl+o` volta), `Espaço+b` põe os
  backlinks no `:copen` (via `zk list --link-to`) e `[[` + `Tab` completa nome de
  nota. `:find nome` abre qualquer nota do vault. Pensado pro modo viagem (TTY),
  junto com `zk newday`, `zk newfacul` e `zk edit -i`.
- **Markdown semi-renderizado:** `vim/.vim/after/syntax/markdown.vim` esconde as
  marcações (`#`, `**`, `[[ ]]`, crases, `(url)`, `- ` de lista vira `•`, `- [x]` vira
  `✓`, `---` vira régua) e só mostra cru na linha do cursor, como o live preview do
  Obsidian. Vale pra qualquer `.md`; `:set cole=0` volta tudo cru. Limite do vim: a
  quebra de linha conta o texto cru, então linha com link comprido quebra antes da hora.
  Tabelas: o `after/ftplugin/markdown.vim` dobra a tabela crua (fold) e desenha no
  lugar dela uma tabela pronta em texto virtual (text property do vim 9), com
  colunas que cabem na janela e células quebrando linha dentro da coluna. Cursor
  entrou na tabela, ela abre crua (com `│` no lugar de `|`) pra editar; saiu,
  volta a ser desenhada. O arquivo não muda. Esconder marcação não serve pra
  tabela larga porque o vim quebra linha contando o texto cru.
- **Extensões:** `xargs -n1 code --install-extension < vscode/.config/Code/User/extensions.txt`;
  depois de instalar/remover alguma, `code --list-extensions > vscode/.config/Code/User/extensions.txt`.
- **Máquina nova:** crie `~/.config/Code/User` antes do `stow vscode` (o `SetNiri.sh`
  já faz), senão o stow linka a pasta `~/.config/Code` inteira e o VS Code passa
  a gravar cache dentro do repo.

## Arquivados: Hyprland, nvim e companhia

O Hyprland (com waybar, wofi, hyprpaper, `show-keybinds` e os 4 `.conf` de layout),
o sway, o foot, o swaylock e o nvim saíram do repo em nov/2026. O último estado de
todos está na branch `morto` (a tag `hyprland-final` é o mesmo Hyprland, sem o nvim novo):

```bash
git checkout morto -- nvim hypr   # traz de volta só o que quiser
```

## Scripts (`scripts/.local/bin`)

- `att_diaria.sh`: atualiza o sistema (dnf) no boot, no máximo uma vez por dia.
  Antes disso, a cada boot, põe a `~/.ssh/oci_ed25519` no ssh-agent com o mesmo
  sudo: a senha da chave sai de `/root/.oci_ed25519.senha` pelo `oci-askpass`.
  Criar o arquivo uma vez:
  `sudo bash -c 'umask 077; read -rsp "senha da chave: " s; printf %s "$s" > /root/.oci_ed25519.senha'`
- `oci-askpass`: o `SSH_ASKPASS` do item acima (`sudo -n cat` no arquivo da senha).
- `tcd`: compila e roda (C, Python, shell) pelo nome do arquivo.
- `kitty-atalhos [filtro]`: os atalhos do kitty (padrão + `kitty.conf`), o `-h` que ele não tem.
- `aba [N] NOME`: renomeia a aba do kitty onde você está, ou a aba N (o número da
  barra); sem nome, volta ao automático. Nome que começa com número: `aba -- 2026 notas`.
  `aba -n [NOME]` abre aba nova na pasta atual. `aba -x` fecha a aba atual; com
  alvos, fecha outras da mesma janela: número da barra ou glob no título, entre
  aspas pro bash não expandir (`aba -x 'teste*' 3`). A atual, se entrar, fecha por último.
  `aba -s A [B]` troca as abas A e B de lugar (sem B, A com a atual); o foco fica
  onde estava. Pra só empurrar a atual, Ctrl+Shift+. e Ctrl+Shift+, (padrão do kitty).
  Dentro do tmux (modo viagem) faz tudo isso com as abas do tmux. Teste: `bash aba_test.sh`.
- `viagem [volta]`: entra e sai do modo viagem, a sessão de TTY puro (abaixo).
  Teste: `bash viagem_test.sh`.

### Modo viagem (TTY)

Uma sessão à parte, ao lado do niri, Hyprland e GNOME: TTY puro no tty3 com o
tmux, sem gdm e sem sessão gráfica nenhuma rodando por trás. Entra de três jeitos:

- **Tela de login**: engrenagem → "Viagem (TTY)", senha. A tela de login esquece
  a escolha depois (volta a sugerir o niri), senão o próximo login cairia nela.
- **`viagem`** num terminal do niri ou num TTY: pergunta antes se o niri tem
  janela aberta (mostra quantas).
- `systemctl start viagem@$USER`.

Lá dentro: fonte dobrada, brilho em 30% (`brightnessctl set 50%` muda), abas no
tmux (`Alt+t`, `Alt+1..9`, `Alt+j`/`Alt+ç`), tela dividida no tmux (`Alt+v`,
`Alt+o` alterna), split no vi (`:vsp`, `Ctrl+w` + jklç). `Ctrl+b d` sai do tmux
pra um shell (`tmux a` volta).

Na volta: `viagem volta`, ou `exit` no shell de fora do tmux. A tela de login
reaparece sozinha e o tmux do modo viagem fecha junto.

Por trás é o serviço `viagem@.service` (em `sistema/`, abaixo): ligar ele desliga
o gdm e vice-versa (`Conflicts=`). Ele também para o `graphical-session.target`
do usuário, porque o niri é serviço do usuário e seguiria rodando sem tela.

## Sistema (`sistema/`)

Ficam fora do stow porque o root executa: um symlink apontando pra home deixaria
um arquivo meu rodar como root.

- `touchpad-resume`: recarrega o driver do touchpad (`i2c_hid_acpi`) depois de
  toda suspensão, porque às vezes ele volta travado.
  `sudo install -m755 -o root -g root sistema/touchpad-resume /etc/systemd/system-sleep/`
- `com.bitwarden.Bitwarden.policy` + `polkit-1`: digital no Bitwarden GUI (flatpak).
  O app destrava pelo polkit, mas no Flatpak não consegue instalar a policy sozinho;
  a policy é a que vem embutida no app. O `polkit-1` põe a digital só no PAM do
  polkit (o `system-auth` continua sem), então **todo** pedido do polkit passa a
  aceitar o dedo, não só o Bitwarden. Quem mostra o pedido é a noctalia
  (`polkit_agent = true`).
  `sudo install -m644 -o root -g root sistema/com.bitwarden.Bitwarden.policy /usr/share/polkit-1/actions/`
  `sudo install -m644 -o root -g root sistema/polkit-1 /etc/pam.d/`
  Depois: Bitwarden → Configurações → "Destravar com autenticação do sistema".

- `viagem@.service` + `viagem.desktop` + `viagem.rules`: o modo viagem como
  sessão da tela de login (acima). A regra do polkit deixa quem é do `wheel` e está
  na frente da máquina ligar o `viagem@` dele e o gdm sem senha; sem ela a sessão
  não funciona, porque a tela de login não tem como perguntar a senha.
  `sudo install -m644 -o root -g root sistema/viagem@.service /etc/systemd/system/`
  `sudo install -m644 -o root -g root sistema/viagem.desktop /usr/local/share/wayland-sessions/`
  (crie a pasta antes com `sudo mkdir -p`)
  `sudo install -m644 -o root -g root sistema/viagem.rules /etc/polkit-1/rules.d/50-viagem.rules`
  `sudo systemctl daemon-reload`

- `micmute-led` + `micmute-led.service`: acende o LED de mute do mic (F4 do
  ThinkPad) quando o `Capture Switch` do ALSA desliga. O `snd_ctl_led` do kernel
  não acompanha esse codec (SOF), então o LED nunca reagia. O serviço escuta o
  `alsactl monitor` e escreve em `/sys/class/leds/platform::micmute`.
  `sudo install -m755 -o root -g root sistema/micmute-led /usr/local/bin/`
  `sudo install -m644 -o root -g root sistema/micmute-led.service /etc/systemd/system/`
  `sudo systemctl daemon-reload && sudo systemctl enable --now micmute-led`

Os caminhos absolutos (`/home/rud/...`) são da minha máquina: troque pelos seus.
