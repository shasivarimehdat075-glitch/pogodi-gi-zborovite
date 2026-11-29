package com.pogodizborovite

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.random.Random

private fun miniText(lang:String, fr:String, sq:String, en:String, mk:String) =
    when(lang) { "fr"->fr; "sq"->sq; "en"->en; else->mk }

@Composable
fun ExtraGameScreen(gameId:Int, language:String, darkMode:Boolean, onBack:()->Unit) {
    val ink = if(darkMode) Color.White else Color(0xFF17233D)
    val panel = if(darkMode) Color(0xFF24365F) else Color(0xFFE7EDF7)
    val accent = Color(0xFF55C9B4)
    var score by remember(gameId) { mutableIntStateOf(0) }
    val titles = mapOf(
        4 to "🧱 Casse-briques", 5 to "🔢 2048", 6 to "💣 Démineur",
        7 to "🧠 Mémoire", 8 to "⭕ Morpion", 9 to "🔣 Sudoku",
        10 to "🐤 Vol d'oiseau", 11 to "🏃 Course infinie", 12 to "🫧 Bubble Shooter",
        13 to "🔴 Puissance 4", 14 to "🧩 Puzzle", 15 to "♟️ Échecs", 16 to "🎨 Tri des couleurs"
    )
    Column(Modifier.fillMaxWidth(), horizontalAlignment=Alignment.CenterHorizontally, verticalArrangement=Arrangement.spacedBy(10.dp)) {
        Text(titles[gameId] ?: "Jeu", color=ink, fontSize=23.sp, fontWeight=FontWeight.Bold)
        Text("🏆 $score", color=accent, fontSize=18.sp, fontWeight=FontWeight.Bold)
        when(gameId) {
            4 -> BrickMini(ink,panel,accent,{score=it})
            5 -> Game2048(ink,panel,accent,{score=it})
            6 -> MinesMini(ink,panel,accent,{score=it})
            7 -> MemoryMini(ink,panel,accent,{score=it})
            8 -> TicMini(ink,panel,accent,{score=it})
            9 -> SudokuMini(ink,panel,accent,{score=it})
            10 -> BirdMini(ink,panel,accent,{score=it})
            11 -> RunnerMini(ink,panel,accent,{score=it})
            12 -> BubbleMini(ink,panel,accent,{score=it})
            13 -> ConnectMini(ink,panel,accent,{score=it})
            14 -> PuzzleMini(ink,panel,accent,{score=it})
            15 -> ChessMini(ink,panel,accent,{score=it})
            16 -> ColorSortMini(ink,panel,accent,{score=it})
        }
        OutlinedButton(onClick=onBack) { Text(miniText(language,"← Retour","← Kthehu","← Back","← Назад")) }
    }
}

@Composable private fun BrickMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var bricks by remember { mutableStateOf((0 until 15).toSet()) }
    var paddle by remember { mutableIntStateOf(2) }
    var message by remember { mutableStateOf("Déplace la raquette et lance la balle.") }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)) {
        Column(verticalArrangement=Arrangement.spacedBy(4.dp)) {
            (0..2).forEach { r -> Row(horizontalArrangement=Arrangement.spacedBy(4.dp)) {
                (0..4).forEach { c -> val id=r*5+c
                    Box(Modifier.weight(1f).height(25.dp).background(if(id in bricks) listOf(Color(0xFFE86C6C),Color(0xFFFFC857),Color(0xFF5BC0BE))[r] else panel,RoundedCornerShape(4.dp)))
                }
            }}
        }
        Text("🏓".padStart(paddle+1,' '),color=accent,fontSize=24.sp)
        Text(message,color=ink)
        Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
            Button(onClick={paddle=(paddle-1).coerceAtLeast(0)}) { Text("◀") }
            Button(onClick={
                if(bricks.isNotEmpty()) { val hit=bricks.random(); bricks=bricks-hit; onScore(15-bricks.size); message="Bien joué ! Continue !" }
                else { bricks=(0 until 15).toSet(); onScore(0); message="Nouvelle partie !" }
            }) { Text("LANCER") }
            Button(onClick={paddle=(paddle+1).coerceAtMost(4)}) { Text("▶") }
        }
        Text("Briques restantes : ${bricks.size}",color=ink)
    }
}

private fun merge2048(input:List<Int>, towardEnd:Boolean):List<Int> {
    val vals=(if(towardEnd) input else input.reversed()).filter{it!=0}.toMutableList()
    val out=mutableListOf<Int>(); var i=0
    while(i<vals.size) {
        if(i+1<vals.size && vals[i]==vals[i+1]) { out.add(vals[i]*2); i+=2 } else { out.add(vals[i]); i++ }
    }
    while(out.size<4) out.add(0)
    return if(towardEnd) out else out.reversed()
}
@Composable private fun Game2048(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var board by remember { mutableStateOf(List(16){0}.let { seed -> listOf(0,5).fold(seed){b,i->b.toMutableList().also{it[i]=2}} }) }
    fun spawn(b:List<Int>):List<Int> { val empty=b.indices.filter{b[it]==0}; if(empty.isEmpty())return b; return b.toMutableList().also{it[empty.random()]=if(Random.nextInt(10)==0)4 else 2} }
    fun move(dir:Int) {
        val next=board.toMutableList()
        if(dir<2) for(r in 0..3){val row=(0..3).map{next[r*4+it]};val m=merge2048(row,dir==1);for(c in 0..3)next[r*4+c]=m[c]}
        else for(c in 0..3){val col=(0..3).map{next[it*4+c]};val m=merge2048(col,dir==3);for(r in 0..3)next[r*4+c]=m[r]}
        if(next!=board){board=spawn(next);onScore(board.filter{it>0}.maxOrNull()?:0)}
    }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)) {
        Column(Modifier.fillMaxWidth().background(panel,RoundedCornerShape(10.dp)).padding(5.dp),verticalArrangement=Arrangement.spacedBy(4.dp)) {
            (0..3).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(4.dp)){(0..3).forEach{c->val v=board[r*4+c]
                Box(Modifier.weight(1f).aspectRatio(1f).background(if(v==0) Color(0xFF52627A) else Color(0xFFB6D7C9),RoundedCornerShape(6.dp)),contentAlignment=Alignment.Center){Text(if(v==0)"" else "$v",color=Color(0xFF17233D),fontWeight=FontWeight.ExtraBold,fontSize=if(v>=1024)18.sp else 22.sp)}
            }}}
        }
        Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){Button(onClick={move(0)}){Text("←")};Button(onClick={move(1)}){Text("→")};Button(onClick={move(2)}){Text("↑")};Button(onClick={move(3)}){Text("↓")}}
        Text("Combine les mêmes nombres pour atteindre 2048.",color=ink,textAlign=TextAlign.Center)
    }
}

@Composable private fun MinesMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var mines by remember { mutableStateOf((0..24).shuffled().take(5).toSet()) }
    var opened by remember { mutableStateOf(emptySet<Int>()) }
    var lost by remember { mutableStateOf(false) }
    fun restart(){mines=(0..24).shuffled().take(5).toSet();opened=emptySet();lost=false;onScore(0)}
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(6.dp)){
        Text("Trouve les cases sans mine.",color=ink)
        (0..4).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(4.dp)){(0..4).forEach{c->val i=r*5+c
            val shown=i in opened || lost
            val count=(listOf(-1,1,-5,5,-6,-4,4,6).count{d->val n=i+d;n in mines && n in 0..24 && (kotlin.math.abs(d)!=1 || n/5==i/5)})
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(shown&&i in mines)Color(0xFFE86C6C) else if(shown)Color(0xFFB6D7C9) else panel,RoundedCornerShape(5.dp)).clickable{
                if(!lost && i !in opened){if(i in mines)lost=true else {opened=opened+i;onScore(opened.size*10)}}
            },contentAlignment=Alignment.Center){Text(if(shown){if(i in mines)"💣" else if(count>0)"$count" else "·"}else"?",color=if(shown)Color(0xFF17233D) else ink,fontWeight=FontWeight.Bold)}
        }}}
        if(lost)Text("Mine ! Recommence.",color=Color(0xFFE86C6C))
        Button(onClick={restart()}){Text("Nouvelle partie")}
    }
}

@Composable private fun MemoryMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var cards by remember { mutableStateOf((listOf("🐶","🐱","🐸","🦊","🐼","🐵","🐧","🦁").flatMap{listOf(it,it)}).shuffled()) }
    var opened by remember { mutableStateOf(emptySet<Int>()) }
    var matched by remember { mutableStateOf(emptySet<Int>()) }
    var moves by remember { mutableIntStateOf(0) }
    var lock by remember { mutableStateOf(false) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(6.dp)){
        Text("Retrouve les 8 paires.",color=ink)
        (0..3).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(5.dp)){(0..3).forEach{c->val i=r*4+c
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(i in matched)Color(0xFF65B98D) else panel,RoundedCornerShape(8.dp)).clickable{
                if(!lock && i !in opened && i !in matched){val n=opened+i;moves++;if(n.size==2){if(cards[n.first()]==cards[n.last()]){matched=matched+n;opened=emptySet();onScore(matched.size*5)}else{opened=n;lock=true}}else opened=n}
            },contentAlignment=Alignment.Center){Text(if(i in opened||i in matched)cards[i] else "❔",fontSize=24.sp)}
        }}}
        Text("Coups : $moves",color=ink)
        if(lock) Button(onClick={opened=emptySet();lock=false}){Text("Retourner les cartes")}
        Button(onClick={cards=cards.shuffled();opened=emptySet();matched=emptySet();moves=0;lock=false;onScore(0)}){Text("Recommencer")}
    }
}

@Composable private fun TicMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var cells by remember { mutableStateOf(List(9){""}) }; var turn by remember { mutableStateOf("X") }; var status by remember { mutableStateOf("À toi de jouer") }
    val wins=listOf(listOf(0,1,2),listOf(3,4,5),listOf(6,7,8),listOf(0,3,6),listOf(1,4,7),listOf(2,5,8),listOf(0,4,8),listOf(2,4,6))
    fun result(b:List<String>):String?=wins.firstOrNull{b[it[0]].isNotEmpty()&&b[it[0]]==b[it[1]]&&b[it[1]]==b[it[2]]}?.let{b[it[0]]}
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Text(status,color=ink)
        (0..2).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(5.dp)){(0..2).forEach{c->val i=r*3+c
            Box(Modifier.weight(1f).aspectRatio(1f).background(panel,RoundedCornerShape(8.dp)).clickable{
                if(cells[i].isEmpty()&&status=="À toi de jouer"){val b=cells.toMutableList();b[i]="X";val win=result(b);if(win!=null){cells=b;status="Bravo ! Tu as gagné";onScore(10)}else if(b.all{it.isNotEmpty()}){cells=b;status="Match nul"}else{val free=b.indices.filter{b[it].isEmpty()};b[free.random()]="O";cells=b;status=if(result(b)!=null)"L'ordinateur a gagné" else if(b.all{it.isNotEmpty()})"Match nul" else "À toi de jouer"}}
            },contentAlignment=Alignment.Center){Text(cells[i],fontSize=34.sp,fontWeight=FontWeight.Bold,color=if(cells[i]=="X")accent else ink)}
        }}}
        Button(onClick={cells=List(9){""};status="À toi de jouer"}){Text("Rejouer")}
    }
}

@Composable private fun SudokuMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    val solution=listOf(1,2,3,4,3,4,1,2,2,1,4,3,4,3,2,1)
    val clues=listOf(1,0,3,0,0,4,0,2,2,0,4,0,0,3,0,1)
    var values by remember { mutableStateOf(clues) }; var chosen by remember { mutableIntStateOf(0) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(7.dp)){
        Text("Mini Sudoku 4×4 : complète les cases.",color=ink)
        (0..3).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(3.dp)){(0..3).forEach{c->val i=r*4+c
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(chosen==i)accent else panel,RoundedCornerShape(4.dp)).clickable{chosen=i},contentAlignment=Alignment.Center){Text(if(values[i]==0)"·" else "${values[i]}",color=ink,fontSize=22.sp,fontWeight=FontWeight.Bold)}
        }}}
        Row(horizontalArrangement=Arrangement.spacedBy(5.dp)){(1..4).forEach{n->Button(onClick={if(clues[chosen]==0){values=values.toMutableList().also{it[chosen]=n};if(values==solution)onScore(100)}}){Text("$n")}}}
        Button(onClick={values=clues;chosen=0;onScore(0)}){Text("Réinitialiser")}
        Text("Sélectionne une case puis un chiffre.",color=ink)
    }
}

@Composable private fun BirdMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var height by remember { mutableIntStateOf(2) }; var obstacle by remember { mutableIntStateOf(4) }; var ended by remember { mutableStateOf(false) }; var points by remember { mutableIntStateOf(0) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Text("Tape sur VOLER pour éviter les obstacles.",color=ink,textAlign=TextAlign.Center)
        Row(Modifier.fillMaxWidth().height(150.dp).background(panel,RoundedCornerShape(12.dp)),horizontalArrangement=Arrangement.SpaceEvenly,verticalAlignment=Alignment.CenterVertically){
            Text("🐤",fontSize=30.sp);Text(if(ended)"💥" else "🟩".repeat((obstacle%4)+1),fontSize=22.sp)
        }
        Text("Altitude : $height / 4",color=ink)
        Button(onClick={if(!ended){height=(height+1)%5;obstacle--;if(obstacle<=0){if(height==2){points++;onScore(points*10);obstacle=4;height=2}else ended=true}}else{ended=false;height=2;obstacle=4;points=0;onScore(0)}}){Text(if(ended)"Recommencer" else "🪽 VOLER")}
    }
}

@Composable private fun RunnerMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var lane by remember { mutableIntStateOf(1) }; var obstacle by remember { mutableIntStateOf(0) }; var ended by remember { mutableStateOf(false) }; var points by remember { mutableIntStateOf(0) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Text("Change de voie pour éviter l'obstacle.",color=ink)
        LaunchedEffect(ended){while(!ended){delay(1300);obstacle=Random.nextInt(3);if(obstacle==lane)ended=true else{points++;onScore(points*5)}}}
        Row(Modifier.fillMaxWidth().height(120.dp).background(panel,RoundedCornerShape(12.dp)),horizontalArrangement=Arrangement.SpaceEvenly,verticalAlignment=Alignment.CenterVertically){(0..2).forEach{i->Text(if(i==lane)"🏃" else if(i==obstacle)"🚧" else "·",fontSize=30.sp)}}
        Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){(0..2).forEach{i->Button(onClick={lane=i}){Text("Voie ${i+1}")}}}
        if(ended)Button(onClick={ended=false;points=0;lane=1;obstacle=0;onScore(0)}){Text("Recommencer")}
    }
}

@Composable private fun BubbleMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var bubbles by remember { mutableStateOf(List(12){listOf("🔴","🔵","🟢").random()}) }; var shot by remember { mutableStateOf("🔴") }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Text("Choisis une couleur et éclate les bulles.",color=ink)
        (0..2).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){(0..3).forEach{c->Text(bubbles[r*4+c],fontSize=34.sp)}}}
        Text("Bulle : $shot",fontSize=26.sp)
        Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){listOf("🔴","🔵","🟢").forEach{v->OutlinedButton(onClick={shot=v}){Text(v)}}}
        Button(onClick={val removed=bubbles.count{it==shot};bubbles=bubbles.map{if(it==shot)listOf("🔴","🔵","🟢").random() else it};onScore(scoreForBubble(removed))}){Text("TIRER")}
        Button(onClick={bubbles=List(12){listOf("🔴","🔵","🟢").random()};onScore(0)}){Text("Nouvelle partie")}
    }
}
private fun scoreForBubble(n:Int)=n*10

@Composable private fun ConnectMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var board by remember { mutableStateOf(List(42){0}) }; var red by remember { mutableStateOf(true) }; var status by remember { mutableStateOf("À toi : rouge") }
    fun drop(col:Int) {val row=(5 downTo 0).firstOrNull{board[it*7+col]==0}?:return;val b=board.toMutableList();b[row*7+col]=if(red)1 else 2;board=b
        val player=b[row*7+col];val dirs=listOf(1,7,6,8);val won=(0..41).any{i->b[i]==player&&dirs.any{d->(0..3).all{k->val p=i+d*k;p in 0..41&&b[p]==player&&(d!=1||p/7==i/7)}}}
        if(won){status=if(player==1)"Rouge gagne !" else "Jaune gagne !";if(player==1)onScore(20)}else{red=!red;status=if(red)"À toi : rouge" else "À toi : jaune"}
    }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(5.dp)){
        Text(status,color=ink)
        Row(horizontalArrangement=Arrangement.spacedBy(3.dp)){(0..6).forEach{c->TextButton(onClick={drop(c)}){Text("↓")}}}
        (0..5).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(3.dp)){(0..6).forEach{c->val v=board[r*7+c]
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(v==1)Color(0xFFE65353) else if(v==2)Color(0xFFFFD34F) else panel,RoundedCornerShape(50)))
        }}}
        Button(onClick={board=List(42){0};red=true;status="À toi : rouge";onScore(0)}){Text("Rejouer")}
    }
}

@Composable private fun PuzzleMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    var tiles by remember { mutableStateOf((1..8).toList()+0) }; var moves by remember { mutableIntStateOf(0) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(6.dp)){
        Text("Range les nombres dans l'ordre.",color=ink)
        (0..2).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(4.dp)){(0..2).forEach{c->val i=r*3+c;val v=tiles[i]
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(v==0)panel else accent,RoundedCornerShape(7.dp)).clickable{
                if(v==0){ } else {val z=tiles.indexOf(0);if(kotlin.math.abs(z/3-i/3)+kotlin.math.abs(z%3-i%3)==1){tiles=tiles.toMutableList().also{it[z]=it[i];it[i]=0};moves++;if(tiles==(1..8).toList()+0)onScore(100)}}
            },contentAlignment=Alignment.Center){Text(if(v==0)"" else "$v",color=Color(0xFF17233D),fontSize=24.sp,fontWeight=FontWeight.Bold)}
        }}}
        Text("Déplacements : $moves",color=ink)
        Button(onClick={tiles=(1..8).toList()+0;repeat(80){val z=tiles.indexOf(0);val opts=(0..8).filter{i->kotlin.math.abs(i/3-z/3)+kotlin.math.abs(i%3-z%3)==1};val n=opts.random();tiles=tiles.toMutableList().also{it[z]=it[n];it[n]=0}};moves=0;onScore(0)}){Text("Mélanger")}
    }
}

@Composable private fun ChessMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    val initial=listOf("♜","♞","♝","♛","♚","♝","♞","♜")+List(8){"♟"}+List(32){""}+List(8){"♙"}+listOf("♖","♘","♗","♕","♔","♗","♘","♖")
    var board by remember { mutableStateOf(initial) }; var selected by remember { mutableIntStateOf(-1) }; var white by remember { mutableStateOf(true) }
    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(6.dp)){
        Text("Échecs : sélectionne une pièce puis une case.",color=ink,textAlign=TextAlign.Center)
        (0..7).forEach{r->Row(horizontalArrangement=Arrangement.spacedBy(1.dp)){(0..7).forEach{c->val i=r*8+c;val light=(r+c)%2==0
            Box(Modifier.weight(1f).aspectRatio(1f).background(if(selected==i)accent else if(light)Color(0xFFE6D5B8) else Color(0xFF8B6B4A)).clickable{
                if(selected<0){if(board[i].isNotEmpty() && ((board[i].first().isUpperCase())==white))selected=i}
                else if(i!=selected){val b=board.toMutableList();b[i]=b[selected];b[selected]="";board=b;selected=-1;white=!white;if(b[i] in listOf("♟","♙"))onScore(1)}else selected=-1
            },contentAlignment=Alignment.Center){Text(board[i],fontSize=if(board[i].isEmpty())8.sp else 22.sp,color=Color.Black)}
        }}}
        Text(if(white)"Aux blancs" else "Aux noirs",color=ink)
        Button(onClick={board=initial;selected=-1;white=true;onScore(0)}){Text("Nouvelle partie")}
    }
}

@Composable private fun ColorSortMini(ink:Color,panel:Color,accent:Color,onScore:(Int)->Unit) {
    val palette = listOf(Color(0xFFE85D75), Color(0xFF4E9DE6), Color(0xFF65B98D))
    val initialTubes: List<List<Int>> = listOf(listOf(0, 1, 2), listOf(1, 2, 0), listOf(2, 0, 1), emptyList())
    var tubes by remember { mutableStateOf<List<List<Int>>>(initialTubes) }
    var source by remember { mutableIntStateOf(-1) }

    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("Trie chaque couleur dans son tube.", color = ink)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.Bottom) {
            for (idx in 0 until tubes.size) {
                val tube = tubes[idx]
                Column(
                    modifier = Modifier
                        .width(62.dp)
                        .height(150.dp)
                        .background(if (source == idx) accent else panel, RoundedCornerShape(12.dp))
                        .clickable {
                            if (source == -1) {
                                if (tube.isNotEmpty()) source = idx
                            } else if (source != idx) {
                                val from = tubes[source]
                                val to = tubes[idx]
                                if (from.isNotEmpty() && to.size < 3 && (to.isEmpty() || to.last() == from.last())) {
                                    val updated = tubes.toMutableList()
                                    updated[source] = from.dropLast(1)
                                    updated[idx] = to + from.last()
                                    tubes = updated
                                    if (updated.all { it.isEmpty() || (it.size == 3 && it.distinct().size == 1) }) onScore(100)
                                }
                                source = -1
                            } else {
                                source = -1
                            }
                        },
                    verticalArrangement = Arrangement.Bottom,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    for (colorIndex in tube) {
                        Box(
                            Modifier
                                .fillMaxWidth()
                                .weight(1f)
                                .padding(3.dp)
                                .background(palette[colorIndex], RoundedCornerShape(5.dp))
                        )
                    }
                    Text("${idx + 1}", color = ink)
                }
            }
        }
        Button(onClick = { tubes = initialTubes; source = -1; onScore(0) }) {
            Text("Recommencer")
        }
    }
}
