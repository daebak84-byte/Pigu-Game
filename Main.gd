extends Node2D
const S = preload("res://Story.gd")
const FONT = preload("res://sport.otf")
const HERO = preload("res://hero.webp")
const MT = preload("res://mount.webp")
const GYM = preload("res://gym.webp")
const COMIC = preload("res://comic.webp")
const TEAM = preload("res://team.png")
const W = Color.WHITE
const N = Color("0a1432")
const B = Color("164dd1")
const D = Color("0b1736ed")
const Y = Color("ffdb38")
const R = Color("ed3a4b")
const M = Color("62f4e5")
const SAVE = "user://king_hand_2.cfg"
const LANES = [330,640,950]
var screen="title"
var zones=[]
var chapter=0
var cleared=0
var seen=false
var page=0
var timer=0.0
var clock=0.0
var tries=0
var score=0
var hold=0.0
var notice=""
var good=false
var target=0
var lane=1
var tip_remaining=0.0
var fired=0.0
var pattern=[]
var chosen=[]
var preview=0.0
var last_lane=-1
var enemies=[]
var allies=[]
var phase=""
var user=0
var opponent=5
var duration=1.0
var start_pos=Vector2.ZERO
var end_pos=Vector2.ZERO
var power=0
var armor=0
var jump=0.0
var tap_stage=-1
var counter=false
var passing=false
var result=false
var paused=false
var muted=false
var audio=[]
var saved=true
var prev_screen=""
var anim=0.0
var volley=0
var shield=-1
var form=0
var hot=false
var assist=0
var names=["강예준","윤하늘","최도윤","이서진","박지우","한태오","김소라","차민호","송나리","박지호"]

func _ready():
 get_tree().quit_on_go_back=false
 if not restore(SAVE) and restore(SAVE+".bak"):
  save_run()
 for i in 5:
  var wav=AudioStreamWAV.new()
  wav.format=AudioStreamWAV.FORMAT_16_BITS
  wav.mix_rate=22050
  var data=PackedByteArray()
  var n=[1800,4200,5800,9300,4800][i]
  data.resize(n*2)
  var angle=0.0
  for j in n:
   var f=float(j)/n
   angle+=TAU*[530.0,195.0,490.0,125.0,145.0][i]*(1.0+f*[0.2,-0.7,1.0,-0.75,2.0][i])/22050
   var sample=sin(angle)*(1-f)+randf_range(-1,1)*(0.32 if i in [1,3,4] else 0.01)*(1-f)
   data.encode_s16(j*2,int(7800*sample))
  wav.data=data
  var a=AudioStreamPlayer.new()
  a.stream=wav
  add_child(a)
  audio.append(a)

func sound(i):
 if not muted: audio[i].play()

func restore(path):
 if not FileAccess.file_exists(path):return false
 var config=ConfigFile.new()
 if config.load(path)!=OK:return false
 var stage=config.get_value("run","stage",-1)
 var watched=config.get_value("run","seen",-1)
 var quiet=config.get_value("run","quiet",false)
 if typeof(stage)!=TYPE_INT or stage<0 or stage>5:return false
 if typeof(watched)!=TYPE_BOOL or typeof(quiet)!=TYPE_BOOL:return false
 if stage>0 and not watched:return false
 cleared=stage
 seen=watched
 muted=quiet
 return true

func save_run():
 var file=ConfigFile.new()
 file.set_value("run","stage",cleared)
 file.set_value("run","seen",seen)
 file.set_value("run","quiet",muted)
 saved=false
 if file.save(SAVE+".tmp")!=OK:return
 var dir=DirAccess.open("user://")
 if dir==null:return
 if dir.rename(SAVE+".tmp",SAVE)!=OK:return
 saved=true
 if file.save(SAVE+".spare")==OK:
  dir.rename(SAVE+".spare",SAVE+".bak")

func stat(i):
 return 5+(3 if cleared>i else 0)+(1 if cleared==5 else 0)

func go(dest):
 tip_remaining=0.0
 screen=dest
 zones.clear()
 timer=0.0
 hold=0.0
 paused=false
 notice=""
 page=0
 queue_redraw()

func rect(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func panel(x,y,w,h,c):
 draw_colored_polygon(PackedVector2Array([Vector2(x+14,y),Vector2(x+w,y),Vector2(x+w-14,y+h),Vector2(x,y+h)]),c)

func txt(s,x,y,size=26,c=W,w=1200,edge=0):
 var pos=Vector2(x-w*0.5,y+size*.34)
 if edge>0:draw_string_outline(FONT,pos,str(s),HORIZONTAL_ALIGNMENT_CENTER,w,size,edge,N)
 draw_string(FONT,pos,str(s),HORIZONTAL_ALIGNMENT_CENTER,w,size,c)

func button(s,x,y,w,id,c=B,h=68,sz=26):
 panel(x,y+5,w,h,N)
 panel(x,y,w,h,c)
 rect(x+14,y,w-16,3,Color(1,1,1,.38))
 txt(s,x+w*.5,y+h*.5,sz,N if c in [Y,M] else W,w-13)
 zones.append([Rect2(x,y,w,h),id])

func bg(tex,dim=0.0):
 draw_texture_rect(tex,Rect2(0,0,1280,720),false)
 if dim>0:rect(0,0,1280,720,Color(.015,.04,.13,dim))

func person(idx,x,y,h=148,pose=8):
 draw_texture_rect_region(TEAM,Rect2(x-h*.5,y-h,h,h),Rect2(192*pose,192*idx,192,192))

func ring(p,r,c,thick=5):
 draw_arc(p,maxf(r,1),0,TAU,56,c,thick,true)

func ball(p,r=27,flame=false):
 if flame:
  for j in range(5,0,-1): draw_circle(p,r+j*5,Color(1,.43,.03,.14))
 draw_circle(p,r+3,N)
 draw_circle(p,r,Color("c63819"))
 draw_circle(p-Vector2(1,r*.11),r*.87,Color("ff9621"))
 draw_circle(p-Vector2(r*.17,r*.3),r*.6,Y)
 var dir=Vector2.from_angle(clock*7)
 draw_line(p-dir*r,p+dir*r,N,3,true)
 ring(p,r*.66,Color("a63d21"),2)
 draw_circle(p-Vector2(.32,.43)*r,r*.19,W)

func header(label,sub=""):
 rect(0,0,1280,92,D)
 rect(0,89,1280,3,Y)
 txt(label,270,44,32,Y,520)
 txt(sub,768,45,22,W,505)
 button("목록",1116,14,143,"exit",B,58,24)

func _draw():
 zones.clear()
 if screen=="title":
  bg(HERO)
  panel(758,0,640,720,Color("03113d66"))
  txt("왕 손 이 의   산 속   특 훈",995,142,26,M,500,5)
  txt("열혈피구",995,230,79,W,540,14)
  txt("강예준",995,331,106,Y,547,16)
  button("스토리 시작" if not seen else "스토리 이어하기",780,439,431,"play",Y,83,34)
  button("장비 가방",780,543,218,"gear")
  button("첫 장면",1004,543,207,"intro")
  button("소리 끔" if muted else "소리 켬",22,20,156,"sound",D,54,22)
  txt("산악 특훈편    /    SEASON  01",990,659,20,W,480,4)
 elif screen in ["intro","ending"]:
  var lines=S.STORY if screen=="intro" else S.END
  var a=lines[page]
  var size=COMIC.get_size()*.5
  draw_texture_rect_region(COMIC,Rect2(0,0,1280,720),Rect2(Vector2(a[0]%2,floori(a[0]/2.0))*size+Vector2(4,4),size-Vector2(8,8)))
  rect(0,485,1280,235,D)
  panel(44,453,595,61,B)
  txt(a[1],341,483,27,Y,557)
  var l=a[2].split("\n")
  for i in l.size():txt(l[i],639,546+i*45,29,W,1230)
  txt("%02d   /   %02d"%[page+1,lines.size()],124,662,25,M)
  if page>0:button("이전",212,627,166,"prev",B,62)
  button("다음" if page+1<lines.size() else "수련 지도",965,627,268,"next",Y,62)
 elif screen=="map":
  bg(MT,.29)
  header("왕손이의 수련 지도","특훈  %d / 4   •   %s"%[min(cleared,4),"우승!" if cleared==5 else "인왕산"])
  for i in 5:
   var y=130+i*103
   var x=93+i*42
   var col=M if i<cleared else Y if i==cleared else Color("253456")
   panel(x,y,735,86,D)
   panel(x,y,104,86,col)
   txt("%02d"%(i+1),x+50,y+42,32,N if i<=cleared else W)
   txt(S.CHAPTERS[i],x+311,y+41,27,W,403)
   txt("다시 도전" if i<cleared else "도전하기" if i==cleared else "잠김",x+612,y+41,25,col if i<=cleared else Color("a7b4cb"))
   if i<=cleared:zones.append([Rect2(x,y,735,86),i])
  button("장비 가방",991,160,231,"gear",Y)
  button("첫 장면",991,251,231,"intro")
  if cleared==5:button("엔딩 보기",991,342,231,"ending")
  txt("기기에 자동 저장" if saved else "저장 실패 · 현재 실행 중에만 유지",640,680,21,W,700,5)
 elif screen=="gear":
  bg(MT,.54)
  header("주장의 장비 가방","획득 즉시 장착   •   같은 보상은 한 번만")
  panel(53,136,384,521,D)
  person(0,242,427,293,8)
  txt("강예준   /   주장",243,460,28,Y)
  for i in 4:
   txt(["투력","포구","수비","전술"][i]+"  "+str(stat(i)),156+i%2*168,531+floori(i/2.0)*61,25,M)
  for i in 5:
   var y=136+i*106
   panel(467,y,750,95,D)
   txt(S.REWARD[i],657,y+46,26,Y if i<cleared else W,330)
   txt(S.EFFECT[i] if i<cleared else "%d장 통과 보상"%(i+1),1003,y+47,21,M if i<cleared else W,400)
 elif screen=="brief":
  bg(MT if chapter!=4 else GYM,.26)
  panel(115,107,1050,517,D)
  var tip=S.TIPS[chapter]
  txt("제%d장   /   "%(chapter+1)+S.CHAPTERS[chapter],640,182,43,Y)
  txt(tip[0],640,267,28,M)
  txt(tip[1],640,319,30)
  txt(tip[2],640,404,29,Y)
  txt(tip[3],640,454,25)
  button("목록",285,511,262,"exit")
  button("경기 시작" if chapter==4 else "수련 시작",587,511,404,"start",Y)
 elif screen=="game":
  if chapter==4:draw_match()
  else:draw_training()
  if paused:
   zones.clear()
   rect(0,0,1280,720,Color("060e27cf"))
   txt("잠깐 쉬자!",640,276,62,Y)
   button("목록",343,391,253,"exit")
   button("계속하기",630,391,306,"pause",Y)
 elif screen=="result":
  bg(GYM if chapter==4 else MT,.49)
  panel(164,86,952,552,D)
  txt("재대결 승리!" if result and chapter==4 else "수련 통과!" if result else "한 번 더 해 보자!",640,173,58,Y)
  txt(S.AFTER[chapter] if result else S.TIPS[chapter][2],640,258,30)
  if result:
   txt("장착 완료    /    "+S.REWARD[chapter],640,361,37,M)
   txt(S.EFFECT[chapter],640,425,27)
  else:
   txt("아현초의 승리" if chapter==4 else "성공   %d회"%score,640,360,39,M)
   txt("이번에는 공이 오기 직전에 받아 봐!" if chapter==4 else "정상까지 함께 가자, 주장!",640,434,27)
  button("수련 지도",298,510,286,"exit")
  button("엔딩 보기" if result and chapter==4 else "다음 장" if result else "다시 도전",610,510,369,"continue",Y)

func _input(e):
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  for z in range(zones.size()-1,-1,-1):
   if zones[z][0].has_point(e.position):
    var command=zones[z][1]
    if screen=="game" and chapter==3 and typeof(command)==TYPE_INT and tap_stage!=last_lane:
     return
    act(command)
    return
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:
   if screen=="game":act("pause")
   elif screen!="title":act("exit")
  elif e.keycode in [KEY_ENTER,KEY_SPACE,KEY_Z,KEY_F]:
   if paused:act("pause")
   elif screen=="game":act("action")
   elif screen=="map":act(mini(4,cleared))
   elif screen=="gear":act("exit")
   else:act({"title":"play","intro":"next","ending":"next","brief":"start","result":"continue"}.get(screen,""))
  elif screen=="game" and not paused:
   if chapter==1 and hold<=0 and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
    lane=clampi(lane+(1 if e.keycode in [KEY_RIGHT,KEY_D] else -1),0,2)
   if chapter==4:
    if e.keycode in [KEY_E,KEY_C]:act("pass")
    if e.keycode==KEY_X:act("jump")
    if e.keycode==KEY_Q:act("fire")
    if e.keycode==KEY_TAB:act("scheme")
   if e.keycode>=KEY_1 and e.keycode<=KEY_9 and chapter in [1,2,3]:
    act(e.keycode-KEY_1)

func act(id):
 queue_redraw()
 if typeof(id)==TYPE_INT:
  if screen=="map" and id<=cleared:
   chapter=id
   go("brief")
  elif screen=="game" and not paused and hold<=0:
   if chapter==1 and id<3:lane=id
   if chapter==2 and preview<=0 and id<9:
    if chosen.has(id):chosen.erase(id)
    else:chosen.append(id)
    if chosen.size()==5:
     chosen.sort()
     judge(chosen==pattern,"다섯 자리, 정확해!","발자국을 다시 봐. 같은 진형으로 한 번 더!")
   if chapter==3 and id<3:
    if last_lane<0:last_lane=id
    else:
     var ok=last_lane==lane and id==target
     judge(ok,"빈틈을 뚫었다!","빨간 수비가 길을 막았어!")
   if chapter==4 and phase=="aim" and enemies.has(id):launch(id,false)
  sound(0)
  return
 match id:
  "sound":
   muted=not muted
   save_run()
  "play":go("map" if seen else "intro")
  "intro","ending":go(id)
  "gear":
   prev_screen=screen
   go("gear")
  "exit":
   if screen=="map":go("title")
   elif screen=="gear":go(prev_screen)
   else:go("map" if seen else "title")
  "next":
   page+=1
   if page>=(S.STORY.size() if screen=="intro" else S.END.size()):
    seen=true
    save_run()
    go("map")
  "prev":page=maxi(0,page-1)
  "start":start_game()
  "continue":
   if not result:start_game()
   elif chapter==4:go("ending")
   else:
    chapter+=1
    go("brief")
  "pause":
   paused=not paused
   zones.clear()
  "review":
   if hold<=0:
    chosen=[]
    preview=2.6
  "action","jump","pass","fire","scheme":
   if screen!="game" or paused or hold>0:return
   if chapter==0:
    fired=cursor()
    judge(abs(fired-target)<radius(),"명중!","조준선이 안쪽에 왔을 때 던져!")
   elif chapter==1:
    var delta=abs(timer-duration)
    var ok=lane==target and delta<=window()
    judge(ok,"완벽한 캐치!" if delta<.09 else "잡았다!","위치가 달라!" if lane!=target else "조금 더 기다려!" if timer<duration else "조금 빨리!")
   elif chapter==4:match_key(id)
   return
 sound(0)

func start_game():
 if chapter>cleared or chapter<0:return
 go("game")
 tries=0
 score=0
 assist=0
 lane=1
 if chapter==4:start_match()
 else:round_start()

func round_start():
 timer=0
 hold=0
 notice=""
 match chapter:
  0:target=randi_range(375,1010)
  1:
   target=(lane+randi_range(1,2))%3
   duration=2.35-tries*.13
  2:
   pattern=[[0,2,4,6,8],[1,3,4,5,7],[0,3,5,7,8]][score].duplicate()
   chosen=[]
   preview=3.5
  3:
   last_lane=-1
   lane=randi()%3
   target=(lane+1+randi()%2)%3

func judge(ok,yes,no):
 if hold>0:return
 tries+=1
 good=ok
 notice=yes if ok else no
 if ok:score+=1
 else:assist+=1
 hold=1.15
 sound(2 if ok else 3)

func finish(ok):
 result=ok
 if ok and chapter==cleared:
  cleared+=1
  save_run()
 go("result")
 sound(2 if ok else 3)

func cursor():
 return 665+425*sin((timer-.42)*(1.65+tries*.075))

func radius():
 return 66+4*stat(0)+min(assist,3)*10

func window():
 return .13+stat(1)*.019+min(assist,4)*.03

func draw_training():
 bg(MT,.1)
 header(S.CHAPTERS[chapter],"성공  %d / %d     남은 기회  %d"%[score,4 if chapter<2 else 3,(7 if chapter<2 else 5)-tries] if chapter!=2 else "진형 완성   %d / 3"%score)
 button("Ⅱ",1032,14,80,"pause",B,57)
 if chapter==0:
  var aim=cursor() if hold<=0 else fired
  rect(235,236,858,8,N)
  for i in 4:draw_circle(Vector2(target,240),radius()*(1-i*.24),[W,R,W,R][i])
  ring(Vector2(target,240),radius(),N)
  draw_line(Vector2(aim,117),Vector2(aim,368),N,11)
  draw_line(Vector2(aim,117),Vector2(aim,368),Y,5)
  ring(Vector2(aim,240),24,Y)
  person(0,638,586,209,10 if hold<=0 else 11)
  var f=1-clampf((hold-.78)/.37,0,1) if hold>0 else 0
  ball(Vector2(576,448).lerp(Vector2(aim,240),f)-Vector2(0,95*sin(f*PI)),30-11*f,true)
  rect(0,590,1280,130,D)
  txt("노란 선이 과녁 안에 들어오면 눌러!",414,651,32)
  button("던지기   Z",860,611,344,"action",Y,83,32)
 elif chapter==1:
  var f=clampf(timer/duration,0,1)
  var end=Vector2(LANES[target],428)
  for i in 3:
   var x=LANES[i]
   draw_circle(Vector2(x,526),55,Color("10173877"))
   if i==lane:person(0,x,552,184,9 if hold>0 and good else 8)
   button(["왼쪽","가운데","오른쪽"][i],x-130,543,260,i,M if lane==i else B,64)
  ring(end,48,W,7)
  ring(end,maxf(12,48+(duration-timer)*83),Y if abs(duration-timer)>window() else M,8)
  ball(Vector2(640,177).lerp(end,f)-Vector2(0,sin(PI*f)*115),15+f*24)
  rect(0,620,1280,100,D)
  txt("먼저 이동! 원이 민트색일 때 받아.",386,666,30)
  button("받기   Z",838,630,350,"action",Y,74,32)
 elif chapter==2:
  rect(272,116,740,460,D)
  for i in 9:
   var x=294+(i%3)*238
   var y=136+floori(i/3.0)*146
   var on=pattern.has(i) if preview>0 or hold>0 else chosen.has(i)
   rect(x,y,216,130,Color("15589b") if not on else Color("1ba999"))
   if on:person(pattern.find(i) if pattern.has(i) else 0,x+108,y+127,123)
   txt(i+1,x+25,y+24,22)
   zones.append([Rect2(x,y,216,130),i])
  rect(0,594,1280,126,D)
  txt("다섯 자리를 기억해!   %d"%ceili(preview) if preview>0 else "같은 칸을 선택해!    %d / 5"%chosen.size(),431,655,32)
  button("다시 보기",864,620,319,"review",B,74)
 elif chapter==3:
  tap_stage=last_lane
  rect(92,118,1096,460,D)
  for i in 3:
   var y=210+i*136
   draw_dashed_line(Vector2(185,340),Vector2(579,y),W,3,10)
   if last_lane>=0:draw_dashed_line(Vector2(579,210+last_lane*136),Vector2(1094,y),M,4,11)
  person(0,185,423,149)
  ball(Vector2(224,345),17)
  for i in 3:
   var y=210+i*136
   if lane!=i:person(6,421,344+(i-1)*82+45,100)
   if target!=i and last_lane>=0:person(7,837,(210+last_lane*136+y)*.5+44,99)
   ring(Vector2(579,y),58,Y if last_lane==i else M,4)
   person(i+1,579,y+53,112)
   ring(Vector2(1094,y),43,R)
   draw_circle(Vector2(1094,y),18,R)
   if last_lane<0:zones.append([Rect2(497,y-65,168,130),i])
   else:zones.append([Rect2(1005,y-66,180,132),i])
  rect(0,588,1280,132,D)
  txt("1   빨간 선수가 막지 않는 길로 패스! 가운데 동료를 눌러." if last_lane<0 else "2   수비가 없는 길을 따라 오른쪽 과녁을 눌러!",640,645,30)
  txt("위에서부터  1   2   3   또는 직접 터치",640,694,20,M)
 if hold>0:
  panel(238,111,804,77,N)
  txt(notice,640,149,32,M if good else Y)

func start_match():
 allies=[0,1,2,3,4]
 enemies=[5,6,7,8,9]
 power=40
 armor=1 if stat(2)>=8 else 0
 form=0
 user=0
 opponent=5
 shield=5
 jump=0
 volley=0
 phase="aim"
 passing=false
 counter=false
 hot=false
 anim=0

func player_pos(i):
 var k=i%5
 var x=[[437,223,215,465,451],[247,415,418,165,169]][form if i<5 else 0][k]
 var y=[411,307,530,243,570][k]
 if i>=5:x=1280-x
 var p=Vector2(x+sin(clock*2.2+i)*17,y+cos(clock*2+i)*14)
 if i==user and jump>0:p.y-=sin(jump*PI/.62)*86
 return p

func match_key(id):
 if phase=="aim":
  tip_remaining=0.0
  if id=="pass":
   if allies.size()>1:
    start_pos=player_pos(user)-Vector2(0,67)
    user=allies[(allies.find(user)+1)%allies.size()]
    end_pos=player_pos(user)-Vector2(0,67)
    passing=true
    phase="pass"
    timer=0
    jump=0
    sound(4)
   else:
    notice="혼자 남았어! 점프해서 가드를 뚫어."
    tip_remaining=1.35
    sound(1)
  elif id=="jump" and jump<=0:
   jump=.62
   sound(4)
  elif id=="scheme":
   form=1-form
   sound(0)
  elif id in ["action","fire"]:
   var best=enemies[0]
   for i in enemies:
    if abs(player_pos(i).y-player_pos(user).y)<abs(player_pos(best).y-player_pos(user).y):best=i
   launch(best,id=="fire")
 elif phase=="defend" and id=="action":
  var error=abs(duration-timer)
  if error<=window():
   counter=error<.105
   power=mini(100,power+stat(3)*5+(20 if counter else 0))
   feedback("완벽한 캐치! 반격 강슛" if counter else "캐치 성공!",true,"return")
  else:miss()

func launch(idx,special):
 if special and power<100:
  notice="SP가 부족해! 공을 잡거나 상대를 맞혀 봐."
  tip_remaining=1.35
  sound(1)
  return
 hot=special
 if hot:power=0
 opponent=idx
 start_pos=player_pos(user)+Vector2(30,-67)
 end_pos=player_pos(idx)-Vector2(0,67)
 duration=start_pos.distance_to(end_pos)/(500+stat(0)*52+(460 if hot else 0))
 phase="super" if hot else "attack"
 timer=0
 anim=.24
 good=hot or passing or counter or (jump>.1 and jump<.52) or opponent!=shield
 sound(4 if hot else 1)

func feedback(s,ok,next_phase):
 good=ok
 notice=s
 hold=1.03
 phase=next_phase
 timer=0
 sound(2 if ok else 3)

func miss():
 if armor>0:
  armor-=1
  feedback("무릎 보호대 발동! 아웃 무효",true,"return")
 else:
  allies.erase(user)
  feedback(names[user]+" 아웃!",false,"return")

func resume_match():
 if enemies.is_empty() or allies.is_empty():
  finish(enemies.is_empty())
  return
 timer=0
 notice=""
 passing=false
 hot=false
 jump=0
 if phase=="return":
  if not allies.has(user):user=allies[0]
  shield=enemies.pick_random()
  phase="aim"
 else:
  counter=false
  volley+=1
  user=allies.pick_random()
  opponent=enemies.pick_random()
  phase="wind"
  duration=maxf(.74,1.32-volley*.064)
  if form==1:duration+=.12

func match_tick(dt):
 anim=maxf(0,anim-dt)
 jump=maxf(0,jump-dt)
 if phase=="pass" and timer>=.32:
  phase="aim"
  timer=0
 elif phase=="super" and timer>=.72:
  phase="attack"
  timer=0
  anim=.24
  sound(1)
 elif phase=="attack" and timer>=duration:
  if good:
   enemies.erase(opponent)
   power=mini(100,power+stat(3)*3)
  feedback(names[opponent]+" 아웃!" if good else "상대가 잡았다! 패스 후 공격해 봐.",good,"reply")
 elif phase=="wind" and timer>=1.1:
  phase="defend"
  start_pos=player_pos(opponent)-Vector2(26,67)
  end_pos=player_pos(user)-Vector2(0,67)
  sound(1)
  timer=0
 elif phase=="defend" and timer>duration+window():
  miss()

func draw_match():
 bg(GYM)
 rect(0,194,1280,410,Color("ed9a3b55"))
 draw_rect(Rect2(69,201,1142,389),W,false,6)
 draw_line(Vector2(640,201),Vector2(640,590),W,6)
 ring(Vector2(640,393),88,W)
 rect(0,0,1280,87,N)
 panel(0,7,568,71,B)
 panel(717,7,468,71,R)
 txt("예준 팀     "+str(allies.size()),265,40,36)
 txt("VS",640,39,40,Y)
 txt(str(enemies.size())+"     아현초",942,40,36)
 button("Ⅱ",1187,8,85,"pause",B,65)
 for i in [3,8,1,6,0,5,2,7,4,9]:
  if i not in allies and i not in enemies:continue
  var p=player_pos(i)
  var pose=int(clock*8+i)%8
  if i==user:
   ring(p,24,Y,6)
   pose=11 if anim>0 else 9 if phase=="return" else 8
   txt(names[user],p.x,maxf(162,p.y-147),21,Y,172,6)
  elif i==opponent and phase=="wind":pose=10
  if phase=="aim" and i==shield:
   ring(p-Vector2(0,62),66,M)
   txt("가드",p.x,maxf(162,p.y-144),23,M,125,5)
  person(i,p.x,p.y,137,pose)
  if i>=5 and phase=="aim":zones.append([Rect2(p.x-71,maxf(145,p.y-134),142,p.y+10-maxf(145,p.y-134)),i])
 var hint="가드를 피해서 상대를 터치!    패스 후에는 가드도 뚫을 수 있어."
 if phase=="aim":
  ball(player_pos(user)+Vector2(34,-68),21,power==100)
  if passing:hint="연계 준비 완료! 공격할 상대를 터치해."
 elif phase=="wind":
  ball(player_pos(opponent)-Vector2(-35,110),23)
  hint="상대가 던진다! 원이 민트색이 되는 순간 받아!"
 elif phase in ["attack","pass","defend"]:
  var f=clampf(timer/(.32 if phase=="pass" else duration),0,1)
  var arc=81 if phase!="defend" else (115 if volley%2==0 else -65)
  var p=start_pos.lerp(end_pos,f)-Vector2(0,sin(PI*f)*arc)
  if phase=="defend":
   var now=abs(timer-duration)<=window()
   ring(end_pos,47,W)
   ring(end_pos,maxf(9,47+(duration-timer)*100),M if now else Y,7)
   hint="지금 받아!" if now else "회전공! 원을 봐!" if volley%2==0 else "타이밍을 맞춰!"
  else:hint="불꽃 슛!" if hot else "패스!" if phase=="pass" else "강슛!"
  for j in range(8,0,-1):
   var u=maxf(0,f-j*.017)
   draw_circle(start_pos.lerp(end_pos,u)-Vector2(0,sin(PI*u)*arc),23-j*2,Color(1,.33 if hot else 1,.04 if hot else .86,.68))
  ball(p,27,hot)
 if hold>0 or (phase=="aim" and tip_remaining>0):hint=notice
 panel(192,91,896,53,D)
 txt(hint,640,117,25,Y if hold<=0 or good else W)
 rect(0,609,1280,111,N)
 txt("SP %d%%  ·  보호 %d"%[power,armor],140,646,23,Y)
 rect(33,673,212,12,B)
 rect(33,673,2.12*power,12,Y)
 if phase in ["wind","defend"]:
  button("받기   Z",304,624,924,"action",M if phase=="defend" and abs(timer-duration)<=window() else Y,78,34)
 else:
  button("진형 "+("A" if not form else "B"),264,625,166,"scheme",B,75)
  button("패스 C",436,625,167,"pass",B,75)
  button("점프 X",609,625,163,"jump",B,75)
  button("불꽃슛 Q",778,625,222,"fire",R if power>=100 else Color("404f6f"),75)
  button("던지기 Z",1007,625,239,"action",Y,75)
 if phase=="super":
  draw_texture_rect_region(HERO,Rect2(0,182,1280,310),Rect2(0,145,1310,317))
  rect(0,182,1280,7,Y)
  rect(0,485,1280,7,Y)
  txt("왕손 비기",910,285,45,W,580,8)
  txt("불꽃 슛!",902,381,88,Y,644,13)

func _process(delta):
 if not paused:clock+=minf(delta,.15)
 if screen!="game" or paused:return
 queue_redraw()
 var dt=minf(delta,.15)
 tip_remaining=maxf(0.0,tip_remaining-dt)
 if hold>0:
  hold=maxf(hold-dt,0)
  if hold<=0:
   if chapter==4:resume_match()
   elif score>=(4 if chapter<2 else 3):finish(true)
   elif chapter!=2 and tries>=(7 if chapter<2 else 5):finish(false)
   else:round_start()
  return
 timer+=dt
 if chapter==1 and timer>duration+window():judge(false,"","늦었어! 원이 겹칠 때 받아.")
 if chapter==2:preview=maxf(0,preview-dt)
 if chapter==4:match_tick(dt)

func _notification(what):
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
  if screen=="title":get_tree().quit()
  elif screen=="game":act("pause")
  else:act("exit")
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and screen=="game":
  zones.clear()
  paused=true
  queue_redraw()
