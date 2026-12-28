# Multiplayer

Cada servidor mantém 12 filas, uma por combinação de ante e jogo. Dois jogadores na mesma fila iniciam a partida. Quem entrou primeiro joga com as brancas. Se apenas duas pessoas começarem uma torre e uma delas avançar, elas ficarão em filas diferentes até voltarem à mesma fase.

## Jogar em rede local

1. Um jogador hospeda a partida no menu multiplayer e mantém o jogo aberto.
2. No computador anfitrião, use `127.0.0.1`. Nos demais, informe o IPv4 do anfitrião na rede local. No Windows, `ipconfig` mostra esse endereço no adaptador em uso.
3. Todos usam a mesma porta TCP, por padrão `32145`. Para testar no mesmo computador, conecte duas instâncias a `127.0.0.1`. Use perfis separados para evitar que uma instância sobrescreva a campanha da outra.
4. Entre na fila com o mesmo ante e jogo do adversário. O relógio começa quando os dois se conectam à partida.

Use a versão **0.2.5** nos dois clientes e no servidor. O protocolo 6 amplia o catálogo, admite a sexta carta temporária e transmite as escolhas do Livro, as duas casas do portal e os alvos de Conselho, Ultimato e Rosa. O servidor valida a ação completa e usa a mesma semente de sorteio dos clientes. Servidores da v0.2.3 usam o protocolo 5 e não são compatíveis. O relógio continua contando durante a consulta ao Livro e a simulação local de Casa de Fuga.

O programa aceita IPv4 e `localhost`. O servidor recebe nomes de até 24 caracteres, ante, jogo, cartas, imunidades e ações. Cada cliente recebe o baralho do rival para reproduzir a partida. Esta versão usa TCP em texto aberto, sem contas, autenticação ou reconexão. A campanha fica no cliente. O servidor valida o formato do inventário, mas não consegue confirmar o histórico das compras locais. Use uma rede de confiança. Não há servidor público incluído.

## Servidor dedicado

No pacote portátil, abra o PowerShell na pasta do jogo. Para testar com duas janelas locais e um servidor dedicado, execute as duas primeiras linhas e mantenha a terceira em execução. No menu de cada janela, escolha Multiplayer e busque a partida em `127.0.0.1` sem clicar em Hospedar.

```powershell
Start-Process -FilePath '.\Chess Tower.exe' -ArgumentList '--profile','Jogador1'
Start-Process -FilePath '.\Chess Tower.exe' -ArgumentList '--profile','Jogador2'
& '.\Chess Tower Console.exe' --server 32145 127.0.0.1
```

Também é possível manter o servidor aberto em um terminal independente. A partir da pasta do projeto, com LÖVE 11.5 disponível em `tools`, execute um dos comandos abaixo. Encerre com Ctrl+C.

Somente nesta máquina

```powershell
.\tools\love-11.5-win64\lovec.exe . --server
```

Em todas as interfaces IPv4, para receber outros jogadores

```powershell
.\tools\love-11.5-win64\lovec.exe . --server 32145 0.0.0.0
```

O último argumento pode ser o IPv4 de uma única interface local. Evite iniciar dois servidores na mesma porta. Os clientes devem usar um endereço alcançável dessa interface.

## Regras e diagnóstico

- O servidor mantém o tabuleiro e valida a ordem das ações, o jogador, o alvo e a legalidade de cada lance ou gambito. Ambos os clientes aguardam a confirmação antes de aplicar a jogada. O servidor sorteia a ordem de Fischer e o resultado de Cara ou coroa.
- Controle de mentes cobra tempo do jogador que move as peças. Durante o controle, os dois baralhos ficam bloqueados. A Distorção no espaço-tempo mantém o relógio infinito, com derrota após dez minutos de inatividade na sua vez. Usar cartas e enviar mensagens de conexão não reinicia o prazo.
- O tempo por jogador vem de `src/stages.lua`. Rapid tem 10 minutos, Blitz tem 5 e Bullet tem 2. O servidor sincroniza os relógios a cada segundo e após cada lance.
- Fechar a conexão durante a partida dá vitória ao adversário. Se a conexão parar de responder, o servidor encerra a sessão após 18 segundos sem mensagens. Sair da fila antes do pareamento libera a vaga.
- Em caso de espera prolongada, confira servidor, porta, ante e jogo de ambos. Se a conexão falhar, verifique se o servidor está em execução e se o firewall permite a conexão na rede usada.

## Teste automatizado

```powershell
.\tools\love-11.5-win64\lovec.exe . --test net
```

O teste usa portas temporárias em `127.0.0.1`. Ele cobre clientes TCP reais, filas distintas, versões incompatíveis, lances inválidos, xeque-mate, repetição, tempo esgotado, desistência, queda e hospedagem no jogo. Uma partida com os dois clientes exercita o embaralhamento, o congelamento, as extensões do relógio, a segunda jogada, o controle do rival, a captura de peão em L e o limite de inatividade.
