[![arckhe-zocomputer-dicas — ARCKHÉ AI](capa/capa.png)](https://linnoff88-dev.github.io/arckhe-zocomputer-dicas/guia/)

# zocomputer-dicas

Guia prático (e scripts prontos) para **acessar o [Zo Computer](https://zo.computer)
via SSH** a partir da sua máquina — e usá-lo como servidor de desenvolvimento remoto.

## 📖 Guia de uso

Guia completo (landing + passo a passo): **https://linnoff88-dev.github.io/arckhe-zocomputer-dicas/guia/**

> Todos os exemplos usam **placeholders** (`tsN.zocomputer.io`, `PORT`,
> `<sua-conta>`, `YOUR_PUBLIC_KEY`). Troque pelos valores que o **seu** app Zo
> mostrar. Nada aqui contém endereços reais.

---

## Por que não dá pra usar o IP direto

Antes de tudo, o que **não** funciona (pra você não perder tempo):

- **IP público de saída** (o que aparece em `curl ifconfig.me` dentro do Zo) é um
  **egress/NAT compartilhado**. A porta 22 dele é de outra máquina — o host key
  não bate com o do seu Zo, e sua chave é recusada.
- **IPs privados** (`10.x`, `172.16–31.x`, `192.168.x`) não têm rota da sua
  máquina até o container do Zo — e ainda podem colidir com redes Docker locais.

O caminho correto é expor um **serviço TCP** no app Zo, que cria um **túnel público**
(`tsN.zocomputer.io:PORT`) até a porta 22 do container.

---

## Passo a passo

### 1. Gere/tenha uma chave SSH na sua máquina

```bash
# só se ainda não tiver uma
ssh-keygen -t ed25519 -C "voce@example.com"
cat ~/.ssh/id_ed25519.pub   # esta é a sua CHAVE PÚBLICA
```

### 2. Autorize a chave dentro do Zo

Abra o **Terminal** no app Zo e rode (`scripts/zo-add-key.sh` faz isso):

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 YOUR_PUBLIC_KEY voce@example.com' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

O sshd do Zo usa `PermitRootLogin without-password` + `PasswordAuthentication no`
→ **só entra com chave**, senha não funciona.

### 3. Suba o sshd na porta 22 (dentro do Zo)

O container **não** sobe o sshd na porta 22 sozinho. Sem isso o túnel conecta mas
cai sem banner (`kex_exchange_identification: Connection closed`).
Rode dentro do Zo (`scripts/zo-sshd-up.sh`):

```bash
sudo mkdir -p /run/sshd
sudo service ssh start
sleep 1
grep -q ':0016 ' /proc/net/tcp && echo "22 ESCUTANDO" || echo "22 VAZIA"
```

> `:0016` = porta 22 em hex no `/proc/net/tcp`. Em muitos containers `ss` e
> `netstat` não existem — por isso usamos `/proc/net/tcp`.

### 4. Crie o serviço TCP no app Zo (o túnel)

No app Zo → aba **Sites** → **New Service**:

| Campo             | Valor                                             |
|-------------------|---------------------------------------------------|
| Visibilidade      | **Public**                                        |
| Label             | `ssh`                                             |
| Type              | **TCP** (não HTTP — SSH não é HTTP)               |
| Local port        | `22`                                              |
| Entrypoint        | `sleep infinity` *(obrigatório p/ liberar Create)*|
| Working directory | *(vazio)*                                         |

Clique **Create**. O Zo devolve um endereço TCP público no formato
`tsN.zocomputer.io:PORT` — **é esse o endereço de conexão**.

> O `Entrypoint` é só um processo-fantasma pra satisfazer o formulário; quem
> atende de fato na porta 22 é o sshd que você subiu no passo 3.

### 5. Conecte da sua máquina

```bash
ssh -i ~/.ssh/id_ed25519 -p PORT root@tsN.zocomputer.io
```

Workspace (os arquivos que aparecem no app Zo): **`/home/workspace`**.

### 6. (Opcional) Atalho `ssh zo`

Rode `scripts/zo-ssh-config.sh tsN.zocomputer.io PORT` na sua máquina, ou adicione
à mão em `~/.ssh/config`:

```
Host zo
   HostName tsN.zocomputer.io
   Port PORT
   User root
   ServerAliveInterval 30
   ServerAliveCountMax 3
   IdentityFile ~/.ssh/id_ed25519
   IdentitiesOnly yes
```

Depois é só `ssh zo`.

---

## Scripts prontos

| Script                          | Onde roda        | O que faz                                                  |
|---------------------------------|------------------|------------------------------------------------------------|
| `scripts/zo-add-key.sh`         | **dentro do Zo** | Autoriza uma chave pública no `authorized_keys`            |
| `scripts/zo-sshd-up.sh`         | **dentro do Zo** | Sobe o sshd na porta 22 e confirma que está escutando      |
| `scripts/zo-sshd-autostart.sh`  | **dentro do Zo** | Deixa o sshd subindo automático (best-effort, ver ressalva)|
| `scripts/zo-ssh-config.sh`      | sua máquina      | Grava o atalho `Host zo` no seu `~/.ssh/config`            |
| `scripts/zo-connect.sh`         | sua máquina      | Conecta via túnel (`HOST PORT` por argumento ou env)       |

Todos aceitam `-h`/sem-args e explicam o uso.

---

## Básico para leigos

Se você nunca mexeu com SSH, comece por aqui. Regra de ouro: **sempre saiba em qual
máquina você está** — o mesmo comando dá respostas diferentes na sua máquina e dentro
do Zo.

### Onde eu estou? Quem eu sou?

```bash
whoami      # seu usuário (no Zo geralmente: root)
hostname    # nome da máquina (ajuda a saber se você já entrou no Zo)
pwd         # pasta atual
exit        # sai da sessão SSH e volta pra sua máquina (ou Ctrl+D)
```

Dentro do Zo, o seu conteúdo fica em **`/home/workspace`** (os mesmos arquivos que
aparecem no app Zo).

### Qual é o meu IP?

Existem dois IPs diferentes, e confundir os dois é o erro nº 1:

```bash
# IP interno (o que a máquina tem na rede dela) — NÃO serve pra conectar de fora
hostname -I           # se não existir: ip addr show | grep 'inet '

# IP público de SAÍDA (como a internet te vê)
curl -s ifconfig.me; echo
```

⚠️ **No Zo, nenhum dos dois serve pra conectar.** O IP público é um *egress/NAT
compartilhado* (a porta 22 dele é de outra máquina) e o interno não tem rota até você.
Para entrar, use sempre o endereço do túnel: `tsN.zocomputer.io:PORT`. Veja
"Por que não dá pra usar o IP direto".

### Usuário e senha

```bash
passwd              # troca a senha do usuário atual (pede a atual e a nova)
sudo passwd root    # troca a senha do root (se você tiver sudo)
```

⚠️ **No Zo, trocar a senha não ajuda a entrar por SSH**: o sshd está configurado com
`PasswordAuthentication no`, ou seja, **login por senha está desligado** — só entra com
chave. Trocar senha só serve pro `sudo` e login local.

### Chaves SSH — o essencial

Uma chave é um **par de arquivos** em `~/.ssh/`:

| Arquivo               | O que é           | Pode compartilhar?                     |
|-----------------------|-------------------|----------------------------------------|
| `id_ed25519`          | chave **privada** | **NUNCA** — é a sua senha, na prática  |
| `id_ed25519.pub`      | chave **pública** | Sim — é o que você cola no servidor    |

```bash
ls -l ~/.ssh/                     # ver quais chaves você tem
cat ~/.ssh/id_ed25519.pub         # ver a PÚBLICA (essa você copia)
ssh-keygen -lf ~/.ssh/id_ed25519.pub   # "fingerprint" (identidade curta da chave)
```

**Criar uma chave nova:**
```bash
ssh-keygen -t ed25519 -C "voce@example.com"
# Enter          -> aceita o caminho padrão (~/.ssh/id_ed25519)
# passphrase     -> Enter deixa sem senha; ou digite uma pra proteger a chave
```

**Autorizar uma chave no servidor** (é o `authorized_keys` — a lista de "quem pode
entrar"), rodando **no servidor**:
```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 AAAA... voce@example.com' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```
> Use `>>` (adiciona). Com `>` (um só) você **apaga** as chaves que já estavam lá.
> Cada chave é **uma linha só** — se quebrar em duas, para de funcionar.

**Remover o acesso de uma chave** (no servidor): abra `nano ~/.ssh/authorized_keys`,
apague a linha daquela chave, salve com `Ctrl+X`, `Y`, `Enter`.

**Trocar de chave** = autorize a nova (comando acima), teste que entra com ela, e só
então apague a linha da antiga. Nunca na ordem inversa — você se tranca fora.

### Permissões (a causa mais comum de "não entra")

O SSH **ignora** os arquivos se estiverem "abertos demais". Os números certos:

```bash
chmod 700 ~/.ssh                    # pasta: só você
chmod 600 ~/.ssh/authorized_keys    # lista de chaves autorizadas
chmod 600 ~/.ssh/id_ed25519         # sua chave PRIVADA
chmod 644 ~/.ssh/id_ed25519.pub     # a pública pode ser legível
```

### Comandos do dia a dia

```bash
ssh zo                              # conecta (com o atalho já configurado)
ssh -v zo                           # conecta mostrando o "porquê" (para depurar)
ssh zo 'ls /home/workspace'         # roda UM comando e volta, sem abrir sessão
scp arquivo.txt zo:/home/workspace/ # envia um arquivo pro Zo
scp zo:/home/workspace/log.txt .    # baixa um arquivo do Zo
ssh-keygen -R '[tsN.zocomputer.io]:PORT'   # limpa host key antiga (aviso de "IDENTIFICATION CHANGED")
```

### Segurança em 4 regras

1. **Nunca** envie/cole a chave **privada** (`id_ed25519`, sem `.pub`) em lugar nenhum.
2. Não versione chaves em git (o `.gitignore` deste repo já bloqueia `id_*`).
3. Senha em servidor exposto é frágil — prefira **chave** (e desligue senha, como o Zo faz).
4. Chave com **passphrase** é mais segura; use `ssh-agent` pra não digitar toda hora.

---

## Pegadinhas / avisos

1. **O sshd da porta 22 NÃO persiste no boot.** Se o container reiniciar, a porta
   22 fica vazia e o SSH para até rodar `zo-sshd-up.sh` de novo.
   `zo-sshd-autostart.sh` tenta mitigar, mas containers efêmeros podem ignorar.
2. **Host/porta do túnel podem mudar.** Se o serviço TCP for recriado, o Zo pode
   dar outra porta — atualize `HostName`/`Port` no `~/.ssh/config`.
3. **Serviço Public** é alcançável por qualquer um que descubra `host:porta`, mas
   como senha está desligada e só a chave entra, na prática está protegido. Dá pra
   trocar pra **Private** no app Zo se quiser fechar mais.
4. **O Zo pode já ter um sshd próprio** numa porta alternativa (ex.: `2288`), com
   `AuthorizedKeysFile` apontando pra um caminho gerenciado (ex.:
   `/__substrate/.ssh/authorized_keys`). É um caminho "oficial" alternativo — mas o
   fluxo deste guia (serviço TCP → porta 22 com a sua chave) é autossuficiente.

---

## Diagnóstico rápido

| Sintoma                                                    | Causa provável                         | Fix                                         |
|------------------------------------------------------------|----------------------------------------|---------------------------------------------|
| `Connection closed by ... port PORT` (sem banner)          | sshd não está na porta 22 no container | rodar `zo-sshd-up.sh` **dentro do Zo**      |
| `Permission denied (publickey)`                            | chave não autorizada / caminho errado  | rodar `zo-add-key.sh`; conferir `~/.ssh`    |
| `No route to host` / `Connection timed out` num IP         | tentou IP direto (egress/privado)      | usar o túnel `tsN.zocomputer.io:PORT`       |
| host key mudou / warning `REMOTE HOST IDENTIFICATION`      | serviço recriado / outra máquina        | `ssh-keygen -R "[tsN.zocomputer.io]:PORT"`  |

---

## Referências

- Doc oficial — SSH into Zo: <https://docs.zocomputer.com/ssh-zo>
- Doc oficial — Zo controla sua máquina (caminho inverso): <https://docs.zocomputer.com/ssh-computer>
- Conectar IDE remoto (Cursor/VS Code): <https://www.zo.computer/tutorials/how-to-connect-your-ide-to-a-remote-server>

---

<sub>Projeto ARCKHÉ AI · guia de referência. Sem garantias — Zo é um serviço de terceiros e detalhes podem mudar.</sub>
