# Projeto: JRPG de terror (nome provisório)

## Visão geral
JRPG de terror 2D no estilo Fear and Hunger, com sonhos inspirados em Yume Nikki.
A protagonista é uma menina de 10 anos, clone da esposa morta de um cientista.
Ela vive presa na mansão desse cientista, isolada da cidade. Os traumas dela
aparecem como monstros dentro dos sonhos.

## Stack
- Godot 4.x, GDScript (não usar C#)
- 2D com visão de cima (top-down) e movimento em grid
- Arte provisória: formas e cores simples até a mecânica estar pronta
- Resolução base: 640x360 com escala inteira (pixel art)

## Loop principal
1. **DIA (casa):** o jogador faz tarefas do pai (limpar o chão, arrumar a estante,
   regar a planta...). Nas tarefas e explorando a casa, ele coleta itens.
2. **BANCADA:** ao lado da cama há uma bancada com um relógio. Ali o jogador
   escolhe até N itens (começar com 3) para levar para o sonho.
3. **NOITE (sonho):** uma dungeon bizarra com monstros de trauma. O jogador usa
   os itens levados. O fim da dungeon é sempre um QUADRO (fragmento de memória).
4. **RESULTADO:**
   - Sobreviveu: ganha um fragmento, e o quadro fica menos borrado.
   - Morreu: perde aquele fragmento de verdade. O dia seguinte acontece normalmente.
5. São 3 noites. Final verdadeiro = 3 fragmentos. Qualquer outro resultado = final ruim.

## Arquitetura
- `autoload/GameState.gd`: dia atual, fragmentos (array de bool), inventário,
  itens da bancada, flags da história. Também salva e carrega.
- `scenes/day/`: casa, tarefas, NPC do pai
- `scenes/night/`: dungeons (uma por noite), combate
- `scenes/ui/`: inventário, bancada, diálogo, tela do quadro
- `data/items/*.tres`, `data/enemies/*.tres`: Resources customizados
  (ItemData, EnemyData), para ajustar o balanceamento sem mexer em código
- `data/dialogue/`: diálogos em JSON ou Resource

## Combate (estilo Fear and Hunger)
- Por turnos, com menu (Atacar / Item / Fugir / ...)
- Inimigos têm partes do corpo que podem ser alvo separadamente
- Pouquíssimos recursos: vida e mente (sanidade). Morrer é comum.

## Regras para o Claude
- Fazer passos pequenos e testáveis. Ao terminar, dizer como testar no editor (F5/F6).
- Explicar o que precisa ser feito à mão no editor do Godot (nós, sinais, Input Map).
- Preferir sinais a referências diretas entre cenas.
- Não criar sistemas que ninguém pediu ainda.
- Textos do jogo em português.

## Tom e conteúdo
O trauma aparece de forma simbólica e indireta (monstros, ambientes, objetos,
o quadro). Nada de conteúdo sexual envolvendo a protagonista.
Nada de sobrenatural nos objetos do dia a dia (relógios marcam horas normais).
A protagonista ainda não tem o conceito de mãe: nenhum texto ou desenho dela fala
em mãe/mamãe (o quadro borrado mostra "duas pessoas").

## Arte provisória
- Gerada por código: `python tools/gen_sprites.py` → `assets/sprites/*.png` (só stdlib, seed fixa).
  Para mudar um sprite, edite o script e rode de novo (não edite os PNGs à mão).
- Paleta escura e dessaturada (marrom, vinho, verde-musgo, bege sujo). Nada de roxo.
- Mundo com Camera2D zoom 2 (pixels 2x, sempre inteiro); a UI fica em 640x360.
- Personagem: pele acinzentada, olheiras, cabelo preto desgrenhado, vestido desbotado, descalça.
- Fonte pixelada gerada: `python tools/gen_font.py` → `assets/fonts/pixel.fnt` (BMFont 5x7, com
  acentos). Tema global `assets/ui/theme.tres`, tamanho 22 (= 2x). Use sempre múltiplos de 11.
  Se um texto novo usar um caractere fora da fonte, acrescente o glifo em `gen_font.py`.

## Estado atual
- [x] Cômodos em grid com base comum `scenes/day/grid_room.gd` (mapa em texto → TileMapLayer,
      props, câmera). Quarto (`bedroom.tscn`, cena principal) e corredor (`hallway.tscn`)
- [x] Troca de cena com fade (autoload `Transition`); portas genéricas (`props/door.gd`) com
      `spawn_id`, abrem com E ou encostando (`Interactable.on_touch`)
- [x] Bloqueio por condição reutilizável (`components/condition_lock.gd`: flag + fala)
- [x] Itens data-driven: `ItemData` (`data/items/item_data.gd`) + `.tres` (faca, vestido, bilhete).
      Inventário `[{id, count}]` e equipamentos (4 slots) no GameState; equipado sai da lista
- [x] Menu X (autoload `GameMenu`): aba Personagem (retrato, nome "Filha", HP, equipar/desequipar
      por slot) e aba Itens (descrição, Ler/Usar, Equipar, Voltar). Pausa o jogo
- [x] Item no chão reutilizável (`props/pickup_item.tscn`), lembrado por `Prop.state_key()`
- [x] Bilhete do papai: item-chave (Ler pelo menu), liga `note_taken`, guarda as tarefas do dia e
      libera portas/saídas (que por enquanto dizem "Ainda não implementado.")
- [x] Lista de tarefas do dia na tecla Tab (autoload `TaskList`). As tarefas em si NÃO existem ainda
- [x] Quadros tortos do corredor: arrumar (Sim/Não), ficam retos para sempre (flag por quadro)
- [x] Quarto: estante e planta do quarto (flags próprias), relógio com hora normal, bancada placeholder
- [x] Caixa de diálogo (autoload `Dialogue`: `say` / `ask`); painel modal genérico (`ui/modal_panel.gd`)
- [ ] HP ainda não muda (sem dano/cura); itens CONSUMIVEL e ACESSORIO ainda não existem
- [ ] Sala, cozinha e escritório (as 3 tarefas do bilhete); salvar/carregar
- [ ] Vertical slice: falta tela da bancada de verdade, dormir → sonho curto, 1 luta, 1 quadro
