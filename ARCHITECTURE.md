# Arquitetura do ProjetoSemNome

Este documento descreve como o protótipo está organizado hoje. Ele é um mapa do código atual, não uma promessa de que tudo já está no lugar ideal.

## Visão geral

O jogo é um projeto Godot 4.8 em GDScript, com renderização GL Compatibility e viewport base de 480×270. A experiência começa no menu principal e segue para uma única cena de mundo, onde jogador, recursos coletáveis, animais, floresta, inventário e áudio funcionam juntos.

```mermaid
flowchart TD
    Menu["scenes/main_menu.tscn<br/>main_menu.gd"] --> Main["scenes/main.tscn"]
    Main --> Player["Player<br/>player.gd"]
    Main --> Spawner["WorldSpawner<br/>world_spawner.gd"]
    Main --> Forest["DeepForestBorder<br/>deep_forest_border.gd"]
    Main --> Ambience["NatureAmbience<br/>nature_ambience.gd"]
    Main --> UI["InventoryUI<br/>inventory_ui.gd"]
    Spawner --> Harvestable["Tree / Rock<br/>harvestable.gd"]
    Harvestable --> Pickup["Pickup<br/>pickup.gd"]
    Player --> Inventory["Autoload Inventory<br/>inventory_manager.gd"]
    Pickup --> Inventory
    UI --> Inventory
    Player --> Audio["Autoload AudioManager<br/>audio_manager.gd"]
    UI --> Audio
    Menu --> Audio
    Ambience --> Critters["Bird e Critters"]
    Forest --> Lore["LoreSign<br/>lore_sign.gd"]
```

## Fluxo de inicialização

1. `project.godot` define `scenes/main_menu.tscn` como cena inicial.
2. Os autoloads `Inventory` e `AudioManager` são carregados antes das cenas.
3. `main_menu.gd` monta o menu e os painéis de música/sons e controles.
4. Ao iniciar, o menu troca para `scenes/main.tscn`.
5. A cena principal instancia o jogador, a UI de inventário e o cursor, e cria os nós de mundo, floresta e ambiente.

## Cena principal

`scenes/main.tscn` contém, em linhas gerais:

- `WorldTileMap`: TileMapLayer com `resources/world_tileset.tres`
- `WorldBounds`: colisões que limitam a área jogável
- `WorldObjects`: contêiner Y-sorted onde ficam jogador, recursos e floresta
- `Player`: instância de `scenes/player.tscn`
- `DeepForestBorder`: muro, pinheiros, lanternas e placas de lore
- `InventoryUI`: hotbar, mochila, pausa e painéis
- `CursorDot`: cursor customizado
- `NatureAmbience`: pássaros, folhas, vento e bichinhos

Árvores, pedras e tufos de grama não ficam todos pré-colocados na cena: `world_spawner.gd` os distribui no início e agenda respawn quando um recurso é destruído.

## Sistemas

### Jogador

Arquivo principal: `scripts/player.gd`, com a cena `scenes/player.tscn`.

Responsabilidades atuais:

- Movimento, corrida, agachamento e pulo
- Stamina e exaustão
- Uso de ferramenta e hitbox de impacto
- Direção do corpo e da ferramenta conforme o cursor
- Animações de estados, incluindo sentar, dormir e fidgets
- Câmera, zoom e screen shake
- Interação com pedras e estados especiais

É o script mais acoplado do projeto. Novas mecânicas do jogador devem ser avaliadas como componentes separados antes de entrarem nele.

Componentes vizinhos:

- `scripts/stamina_bar.gd`: desenho da barra de stamina
- `scripts/sleep_bubble.gd`: balão visual de sono
- `resources/player_frames.tres`: frames de animação do jogador

### Inventário e itens

Autoload: `Inventory`, em `scripts/inventory_manager.gd`.

- Registra os itens padrão: espada, picareta, machado, madeira e pedra
- Mantém 18 slots, sendo 6 de hotbar
- Controla seleção, empilhamento, movimentação e abertura do inventário
- Emite `inventory_changed`, `selected_slot_changed` e `inventory_toggled`

`scripts/item_data.gd` define o recurso `ItemData`, com nome, descrição, ícone, tipo de ferramenta, alvo válido, dano e tamanho da pilha.

A apresentação fica em `scripts/inventory_ui.gd` e `scripts/inventory_slot_button.gd`. A UI escuta os sinais do autoload e também concentra hotbar, mochila, menu de pausa, toast de música e painel rápido de música.

### Coleta de recursos

- `scripts/world_spawner.gd`: posiciona árvores, pedras e grama com espaçamento mínimo e respawn
- `scripts/harvestable.gd`: vida, reação ao golpe, queda e drop de árvores/pedras
- `scripts/pickup.gd`: item no chão que pode ser coletado pelo jogador
- `scripts/grass_tuft.gd`: tufo de grama interativo/visual
- `scripts/falling_leaf.gd`: folha caindo ao atingir árvore

Fluxo resumido:

```text
Jogador usa ferramenta
  -> hitbox acerta Harvestable
  -> Harvestable valida a ferramenta e recebe dano
  -> ao quebrar, gera Pickup
  -> Pickup adiciona o item ao autoload Inventory
  -> Inventory emite sinais
  -> InventoryUI atualiza hotbar e mochila
```

### Áudio

Autoload: `AudioManager`, em `scripts/audio_manager.gd`.

Responsabilidades:

- Carregar 10 faixas de música e os efeitos/ambientes
- Controlar reprodução, pausa, avanço, retorno, busca e modos de fila
- Gerenciar canais e volumes de música, efeitos e ambiente
- Tocar SFX por nome
- Emitir sinais quando uma faixa começa ou configurações mudam
- Persistir configurações em `user://audio_settings.cfg`

`scripts/now_playing_toast.gd` mostra a faixa atual. `scripts/dev_music_panel.gd` é o painel rápido de música acessível durante o jogo. `scripts/settings_panels.gd` constrói os painéis compartilhados de música/sons e controles usados no menu e na pausa.

As músicas atuais estão em WAV e dominam o tamanho do repositório. Converter para OGG é uma melhoria futura de peso, não de arquitetura.

### Mundo, floresta e lore

- `scripts/deep_forest_border.gd`: constrói a borda da floresta profunda, muro, lanternas e elementos de cenário
- `scripts/lore_sign.gd`: placa interativa com texto de lore em caixa de diálogo
- `scripts/nature_ambience.gd`: coordena pássaros, vento, folhas e critters
- `scripts/wind_gust.gd`: rajada de vento visual/sonora
- `scripts/bird.gd`: pássaro ambiente

Os critters seguem uma hierarquia simples:

```text
CritterBase
├── CritterButterfly
├── CritterLadybug
├── CritterRaccoon
├── CritterSquirrel
└── CritterWorm
```

Cada critter cuida do próprio movimento e comportamento. `nature_ambience.gd` é quem decide quando eles aparecem no mundo.

### Interface

Grande parte da UI é construída por código, não montada visualmente nas cenas:

- `scripts/main_menu.gd`: menu principal
- `scripts/inventory_ui.gd`: HUD, inventário, pausa e painéis durante o jogo
- `scripts/settings_panels.gd`: fábricas compartilhadas de painéis, botões e controles de áudio
- `scripts/dev_music_panel.gd`: painel rápido de música
- `scripts/now_playing_toast.gd`: aviso da faixa atual
- `scripts/cursor_dot.gd`: cursor customizado

Isso dá flexibilidade, mas torna ajustes visuais menos óbvios para quem espera encontrar tudo no editor de cenas.

## Entradas

As ações principais ficam em `project.godot`: movimento, interagir, construir, inventário, correr, pular, agachar e sentar, além das ações de hotbar. Alguns atalhos de UI e mouse ainda são tratados diretamente nos scripts, como N/F8 para música, scroll para hotbar/zoom e clique para ferramenta.

Ao adicionar um controle novo, prefira criar uma ação no Input Map e documentá-la no README e no painel de controles.

## Persistência

Hoje, só as configurações de áudio são salvas, em `user://audio_settings.cfg`. Inventário, posição do jogador, estado do mundo e progresso de lore não têm save.

## Build

- Preset de exportação: Windows Desktop, em `export_presets.cfg`
- Script de build: `build.ps1`
- Saída local: `builds/ProjetoSemNome.exe`, fora do versionamento

## Dívidas técnicas conhecidas

- `player.gd` concentra responsabilidades demais e é o primeiro candidato a extração de componentes.
- `audio_manager.gd` mistura catálogo de faixas, reprodução, canais, SFX, ambiente e persistência.
- `inventory_ui.gd` mistura HUD, inventário, pausa e painéis.
- UI construída por código dificulta revisão visual rápida.
- Não há testes automatizados.
- Músicas em WAV deixam o repositório pesado.
- O histórico Git ainda é curto, então mudanças grandes devem ser quebradas em commits menores daqui em diante.

## Direção sugerida

1. Manter este mapa atualizado conforme os sistemas mudarem.
2. Extrair componentes do jogador em passos pequenos e testados.
3. Separar catálogo/configuração de áudio da reprodução, se o sistema crescer.
4. Manter a lista viva de bugs e features em [TODO.md](TODO.md), em vez de depender de memória de conversa.
5. Só reorganizar pastas quando houver ganho claro e tempo para validar todas as referências no Godot.
