"""Print a local, self-contained field guide from the native game and its album.

From the game root, run ./sim.sh --guide-data and then this file using
Python with reportlab and pypdf installed. The Mac fonts stay on the Mac.
"""
from pathlib import Path
import json
import sys

from pypdf import PdfReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas

root = Path(__file__).resolve().parents[1]
graph = json.loads((root / 'Build/tmp/pdfs/roads.json').read_text())
album = root / 'Artwork/Postcards'
output = Path(sys.argv[1]) if len(sys.argv)>1 else root/'Play'/'Road book.pdf'
output.parent.mkdir(parents=True, exist_ok=True)

for style, file in [('tower','DIN Condensed Bold'),('sign','DIN Alternate Bold'),
                    ('body','Trebuchet MS'),('bold','Trebuchet MS Bold')]:
    path = Path('/System/Library/Fonts/Supplemental')/(file+'.ttf')
    pdfmetrics.registerFont(TTFont(style, str(path)))
W,H = 960,640
navy='#09212D'
deep='#051923'
teal='#36E6CA'
soft='#98B8BD'
light='#D5E5DD'
cream='#FFF5D8'
yellow='#FFC84C'
rust='#FF835F'
grid='#163C47'
thin='#335461'
ink='#112935'
pg = canvas.Canvas(str(output), pagesize=(W,H), pageCompression=1, invariant=1)
pg.setTitle('Hard Shoulder FM   /   Road book')
pg.setAuthor('Hard Shoulder FM')
pg.setSubject('Driving controls, the mainland route, sixteen jobs, three sailings, Tide FM and the forecourts')

def box(x,y,w,h,colour):
    pg.setFillColor(HexColor(colour))
    pg.rect(x,H-y-h,w,h,stroke=0,fill=1)

def text(s,x,y,size=13,font='body',colour=cream,align='left',limit=None):
    length=pdfmetrics.stringWidth(s,font,size)
    if limit and length>limit: raise ValueError((s, length, limit))
    if align=='right': x-=length
    if align=='centre': x-=length/2
    pg.setFillColor(HexColor(colour))
    pg.setFont(font,size)
    pg.drawString(x,H-y,s)
    return length

def lines(s,x,y,width,size=13,leading=17,colour=light,cap=3,font='body'):
    rows=['']
    for word in s.split():
        candidate=(rows[-1]+' '+word).strip()
        if pdfmetrics.stringWidth(candidate,font,size)>width: rows.append(word)
        else: rows[-1]=candidate
    if len(rows)>cap:raise ValueError((s,rows))
    for i,t in enumerate(rows):text(t,x,y+i*leading,size,font,colour,limit=width)
    return len(rows)

def dot(x,y,r,colour):
    pg.setFillColor(HexColor(colour))
    pg.circle(x,H-y,r,stroke=0,fill=1)

def clip(x,y,w,h):
    p=pg.beginPath()
    p.rect(x,H-y-h,w,h)
    pg.clipPath(p,stroke=0,fill=0)

def path(points,colour=thin,width=1,dashes=None):
    pg.saveState()
    pg.setStrokeColor(HexColor(colour))
    pg.setLineWidth(width)
    pg.setLineCap(1)
    pg.setLineJoin(1)
    if dashes:pg.setDash(dashes)
    p=pg.beginPath()
    p.moveTo(points[0][0],H-points[0][1])
    for x,y in points[1:]:p.lineTo(x,H-y)
    pg.drawPath(p)
    pg.restoreState()

def picture(card,x,y,w,h,fx=.5,fy=.5):
    photo=album/(card+'.jpg')
    iw,ih=ImageReader(str(photo)).getSize()
    scale=max(w/iw,h/ih)
    iw,ih=scale*iw,scale*ih
    pg.saveState()
    clip(x,y,w,h)
    pg.drawImage(str(photo),x-(iw-w)*fx,H-y-h-(ih-h)*(1-fy),iw,ih)
    pg.restoreState()

pages=['Start','Mainland','Jobs','Sailings','On air','Street']
def begin(index):
    pg.bookmarkPage(str(index))
    pg.addOutlineEntry(pages[index-1],str(index))
    box(0,0,W,H,navy)
    box(0,0,W,49,deep)
    box(30,17,5,16,yellow)
    box(38,17,5,16,teal)
    text('HARD SHOULDER FM',54,32,21,'tower')
    text('ROAD BOOK',229,31,12,'sign',soft)
    for i,(label,pos) in enumerate(zip(pages,[329,418,539,620,731,830]),1):
        colour=yellow if i==index else soft
        text(f'{i:02}',pos,31,12,'sign',colour)
        length=text(label.upper(),pos+23,31,13,'sign',cream if i==index else light)
        if i==index: box(pos,46,length+23,3,yellow)
        pg.linkRect('Go to '+label,str(i),(pos-5,H-48,pos+length+32,H-2),relative=0,thickness=0)

def end(index,caption):
    box(30,597,900,.8,thin)
    text(caption,30,622,12,'body',soft,limit=775)
    text(f'{index:02}   /   {len(pages):02}',930,622,14,'sign',teal,'right')
    pg.showPage()

def first():
    begin(1)
    picture('card13',0,49,469,284)
    box(0,330,469,3,teal)
    text('LIZARD POINT     /     CORNWALL',30,365,14,'sign',yellow)
    text('HARD SHOULDER FM',27,448,54,'tower',limit=417)
    text('DUNNET HEAD     /     CAITHNESS',30,475,14,'sign',yellow)
    lines('Pick Start journey. Walk to Nel by the pub, choose a reply and take the tape. Get in the red Midge GT. Keep left and choose a studio. Stop and hand over the tape on foot.',30,513,405,15,21,cream,4)
    text('FIRST GEAR',503,104,47,'tower')
    text('DUALSENSE',716,137,12,'sign',teal)
    text('KEYBOARD',927,137,12,'sign',teal,'right')
    controls=[
        ('Move or steer','Left stick','W A S D'),
        ('Look around','Right stick','Drag mouse'),
        ('Talk, accept, retry','Cross','E'),
        ('Enter or leave','Triangle','F'),
        ('Accelerate','R2','W'),
        ('Brake or reverse','L2','S'),
        ('Jump or handbrake','Square','Space'),
        ('Open the atlas','D-pad up','M'),
        ('Change route','D-pad right','G'),
        ('Change camera','D-pad down','C'),
        ('Pause','Options','Esc')]
    for i,(label,pad,key) in enumerate(controls):
        top=148+i*26
        box(504,top,424,.65,thin)
        text(label,504,top+18,13,'body',light,limit=202)
        text(pad,716,top+18,13,'bold',cream,limit=105)
        text(key,927,top+18,13,'sign',yellow,'right',97)
    text('STOP FOR THE NIGHT',504,470,20,'tower',teal)
    lines('Press K to save and L to reload. Continue picks the newest save. Let go of both triggers and centre the left stick before you unpause.',504,492,423,13,17)
    text('ON THIS MAC',504,554,20,'tower',teal)
    lines('Press 2 for 1080p Touring or 4 for 1080p Metal RT. Press I for frame times and Command-F for full screen.',504,574,423,12.5,15,cap=2)
    end(1,'Pick a tab at the top to jump between pages. All scenery comes from the game.')

towns={t['name']:t['at'] for t in graph['towns']}
towns['Dunnet Head']=next(p['at'] for p in graph['markers'] if p['type']=='finish')
towns['North Kessock']=next(p['at'] for p in graph['markers'] if 'Old Ferry' in p['name'])
ports={p['land']:p for p in graph['ports']}
for p in ports.values():towns[p['name']]=p['from']
order=[0,10,1,2,3,14,11,4,15,5,6,7,12,13,8,9]
jobs={j['id']:j for j in graph['jobs']}
assert set(order)==set(jobs) and len(order)==16

class Chart:
    def __init__(self,x,y,w,h,land,centre,scale):
        self.x,self.y,self.w,self.h=x,y,w,h
        self.centre,self.scale=centre,scale
        box(x,y,w,h,deep)
        pg.saveState()
        clip(x,y,w,h)
        for i in range(int(w//24)+1):
            box(x+24*i,y,.4,h,grid)
        for i in range(int(h//24)+1):
            box(x,y+24*i,w,.4,grid)
        roads=[]
        for r in graph['roads']:
            if r['land']!=land: continue
            pts=[self.point(p) for p in r['path']]
            if any(x-9<=a<=x+w+9 and y-9<=b<=y+h+9 for a,b in pts):
                roads.append((r['spine'],pts))
        for _,pts in roads: path(pts,'#58979B',1.15 if land=='main' else 1.65)
        for main,pts in roads:
            if main:path(pts,yellow,2.2)
        pg.restoreState()

    def point(self,p):
        return (self.x+self.w/2+(p[0]-self.centre[0])*self.scale,
                self.y+self.h/2-(p[1]-self.centre[1])*self.scale)

    def label(self,name,dx,dy,special='',label='',pos=None):
        px,py=self.point(pos or towns[name])
        lx,ly=px+dx,py+dy
        side=1 if dx>0 else -1
        col={'boat':teal,'town':cream,'job':yellow,'end':yellow}.get(special,light)
        label=label or name
        size=12 if special in ('end','job') else 11.5
        font='bold' if special else 'body'
        length=pdfmetrics.stringWidth(label,font,size)
        left=lx if side>0 else lx-length
        if left<self.x+2 or left+length>self.x+self.w-2 or ly<self.y+7 or ly>self.y+self.h-7:
            raise ValueError(('Map margin',label,round(left-self.x),round(left+length-self.x),round(ly-self.y)))
        path([(px,py),(lx-side*8,ly),(lx-side*2,ly)],'#7E9AA1',.72)
        dot(px,py,3.5,deep)
        dot(px,py,2.7 if special else 2,col)
        box(left-1,ly-6.5,length+2,13,deep)
        text(label,left,ly+3.9,size,font,col)
        if special=='boat':
            pg.linkRect('See crossings','4',(left-1,H-ly-6.5,left+length+1,H-ly+6.5),relative=0,thickness=0)
        if special=='job':
            pg.linkRect('See jobs','3',(left-1,H-ly-6.5,left+length+1,H-ly+6.5),relative=0,thickness=0)

    def key(self,label,dx,dy):
        x,y=self.x+dx,self.y+dy
        width=pdfmetrics.stringWidth(label,'sign',10.5)+10
        box(x,y,width,15,'#0F4E53')
        text(label,x+5,y+11,10.5,'sign',cream)

def overview():
    begin(2)
    text('THE NORTHBOUND ROAD',29,102,48,'tower')
    path([(566,88),(585,88)],yellow,2.3)
    text('Main route',594,92,12,'body',light)
    path([(681,88),(700,88)],'#58979B',1.6)
    text('Side roads',709,92,12,'body',light)
    dot(813,88,3,teal)
    text('Ferry terminals',824,92,12,'body',light)
    specs=[
        ('01   /   CORNWALL TO NOTTINGHAM',(2590,6050),.030),
        ('02   /   NOTTINGHAM TO PERTH',(2920,18460),.030),
        ('03   /   PERTH TO THE COAST',(1600,30560),.031)]
    charts=[]
    for i,(title,centre,scale) in enumerate(specs):
        x=30+307*i
        text(title,x,137,15,'sign',teal)
        charts.append(Chart(x,150,286,403,'main',centre,scale))
    a,b,c=charts
    for item in [('The Lizard',18,6,'end'),('Kynance',-6,-11),('Penryn quay',38,10,'boat'),
                 ('Truro',-24,-2,'job'),('Bodmin',53,-8),('Exeter',44,2,'town'),('Amesbury',27,0,'job'),
                 ('Swindon',-33,2),('Oxford',-26,-4,'town'),('Milton Keynes',-48,0,'job'),
                 ('Northampton',-50,1),('Leicester',-30,1),('Nottingham',-37,-3,'town')]:
        a.label(*item)
    for name,x,y in [('A30',38,313),('A303',192,247),('A421',231,144),('M1',252,66)]:a.key(name,x,y)
    for item in [('Nottingham',-36,0,'town'),('Sheffield',-44,0,'job'),('Leeds',-31,0,'town'),
                 ('Scotch Corner',-38,3,'job'),('Bowes',40,-14),('Penrith',-33,0),
                 ('Carlisle',27,2),('Solway freight',-8,-17,'boat'),('Gretna',44,-3,'town'),
                 ('Glasgow',32,4,'town'),('Stirling',34,1),('Perth',26,3,'town')]:
        b.label(*item)
    for name,x,y in [('M1',232,344),('A1(M)',238,247),('A66',108,217),('M74',43,95)]:b.key(name,x,y)
    for item in [('Perth',28,0,'town'),('Pitlochry',21,5,'job'),('Blair Atholl',-30,-2),('Kingussie',-38,1),
                 ('Aviemore',32,0),('Inverness',40,5,'town'),('North Kessock',-23,-5),('Tain',25,4),
                 ('Helmsdale',-38,7),('Wick',-43,3,'job'),('North coast pier',18,-4,'boat'),
                 ('Thurso',-27,-3),('Dunnet Head',-20,-10,'end')]:
        c.label(*item)
    for name,x,y in [('A9',76,300),('A9',161,197),('A99',188,89),('B855',157,5)]:c.key(name,x,y)
    text('NORTH IS UP',30,578,13,'sign',yellow)
    text('Read each strip from the bottom up. Continue on the strip to the right. The map shows game distances.',132,578,13,'body',light)
    end(2,'The mainland spine runs for %.2f km. Take the B855 to the light and sign the coast book on foot.'%(graph['distance']/1000))

tips={
    0:'Carry the tape to the slipway or take the longer cliff run. A rough ride can ruin it.',
    10:'Take the case by Tide FM. Record the wheel and bells in either order, then mix them at the desk.',
    1:'Take the ledgers or search the stalls for a record. Break sight of the patrol before the handoff.',
    2:'Pick the Marlborough or forest gate. Keep the same car all the way to the Vale.',
    3:'Stop at both cabinets, turn the pieces and test the circuit. You have three fuses.',
    14:'Borrow the Plover. Ring once at Whistle or twice at Starlight. Bring the tin to the projector.',
    11:'Stop under the V6 arch in a car. Take all 15 circles clockwise. H6 only counts on the first pass.',
    4:'Work the crane in the melt shop to find the keys. Lose the patrol on the way to the Leeds breakers.',
    15:'Meet Sal on River Street. Drive the last bus to Steel End. Take the brass staff up to the platform.',
    5:'Carry the generator over the A66 or the ridge. Slow down for the bumps to protect the coils.',
    6:'Stay below 52 mph past Blair. Stop for a deer photo if you have time, then wire the receiver.',
    7:'Fit the fuse at John o’ Groats. Tune the dial at Brough. Broadcast from the light on foot.',
    12:'Choose Telegraph or Pelistry, strap down the flowers and take them to the airfield.',
    13:'Pilot the launch, sound a buoy and land on Tresco. Tune the bands and bring back the log.',
    8:'Get the papers to Larne. The A8 runs inland. The Whitehead shop pays extra for a coastal run.',
    9:'Drive the valve over the barriers to Kirkwall. Go via the works or risk the west beach for a bonus.'
}
def job(i,x,y):
    k=order[i-1]
    row=jobs[k]
    text(f'{i:02}',x,y+19,23,'tower',yellow)
    text(row['name'],x+30,y+18,18,'sign',cream,limit=190)
    text(f"£{row['payout']:,}",x+285,y+18,14,'sign',teal,'right')
    text(row['town'],x+30,y+34,10.9,'sign',soft)
    lines(tips[k],x+30,y+50,255,12.2,14.5,light)
def work():
    begin(3)
    text('TWELVE STOPS ON THE MAINLAND',29,102,45,'tower')
    text('ATLAS    /    JOBS',930,94,14,'sign',yellow,'right')
    for i,(card,fy) in enumerate([('card1',.6),('card7',.5),('card11',.54)]):
        x=30+307*i
        picture(card,x,119,286,77,fy=fy)
        box(x,195,286,2,teal)
        for n in range(4):
            y=205+n*96
            if n:box(x,y-6,286,.6,thin)
            job(4*i+n+1,x,y)
    end(3,'Jobs are optional. Prices show the base fee before bonuses. You can retry a failed job from its starting point.')

def islands():
    begin(4)
    text('THREE SAILINGS',29,102,46,'tower')
    lines('Finish or abandon your job and lose any patrol. Stop on the yellow line or board on foot. Use Cross or E to skip the passage.',404,77,525,13.6,17,cream,3)
    specs=[
        ('scilly',(-21710,1470),.093,13),
        ('antrim',(-7520,11650),.057,15),
        ('orkney',(-15120,34020),.050,16)]
    charts=[]
    for i,(land,centre,scale,n) in enumerate(specs):
        x=30+307*i
        port=ports[land]
        text(port['district'].upper(),x,147,28,'tower',cream)
        text(port['name']+'  /  '+port['pier'],x,168,13,'sign',teal,limit=286)
        charts.append(Chart(x,183,286,221,land,centre,scale))
        job(n,x,414)
        box(x,504,286,.7,thin)
        if i==0:job(14,x,511)
        else:
            photo='antrim-card0' if i==1 else 'orkney-card2'
            picture(photo,x,516,286,66,fy=.55)
    a,b,c=charts
    for item in [('Hugh Town',-21,4,'boat'),('The Garrison',-10,15),('Old Town',22,7),
                 ('St Mary’s Airport',-28,14,'town'),('Porthmellon',-24,-8),
                 ('Pelistry',13,-2,'job'),('Telegraph',-30,-12,'job')]:
        a.label(*item)
    for item in [('Belfast',-28,9,'job'),('Newtownabbey',-25,-5),('Carrickfergus',18,3),
                 ('Whitehead',23,-8,'town'),('Larne',21,0,'end')]: b.label(*item)
    b.label('Belfast docks',22,3,'boat',pos=ports['antrim']['to'])
    b.key('A8',78,73)
    for item in [('St Margaret’s Hope',13,-1,'boat'),('Burray',21,0),('St Mary’s',18,-4),
                 ('Kirkwall',-35,4,'end')]:c.label(*item)
    end(4,'Return by the same ferry. Each chart has its own scale. Tresco is reached by launch from Hugh Town.')

def portrait(cell,x,y,side):
    photo=root/'Artwork/Cast.png'
    tile=side/.968
    space=(tile-side)/2
    pg.saveState()
    clip(x,y,side,side)
    pg.drawImage(str(photo),x-tile*(cell%4)-space,H-y-tile*(4-cell//4)+space,tile*4,tile*4,mask='auto')
    pg.restoreState()

def air():
    begin(5)
    text('WHO DROVE TO WICK?',29,105,49,'tower')
    text('TIDE FM     /     97.4',930,94,14,'sign',yellow,'right')
    for i,(who,detail) in enumerate([('JO','Courier'),('NEL','Tide FM'),('MAGS','Passenger'),('FINN','Books'),('MAE','Press')]):
        x=30+i*183
        portrait([0,1,2,3,8][i],x,124,168)
        box(x,291,168,3,teal if i else yellow)
        text(who,x,321,23,'tower')
        text(detail,x+168,319,12,'sign',teal,'right')
    text('“With what, the bit of string on the parcel shelf?”',29,365,24,'bold',cream,limit=899)
    text('01    /    SOMEBODY USED YOUR PLATE',30,406,17,'sign',yellow)
    lines('You were in Cornwall. Your car was in Cornwall. Vane Recovery still billed the lift fund £640 for a trip from Wick. Nel wants the tape of the call. Hear her out at the pub, pick a reply with Up or Down and press E or Cross.',30,429,423,13.5,17.5,cap=5)
    text('02    /    LEAVE A PAPER TRAIL',30,520,17,'sign',yellow)
    lines('Finn has the books in Truro. You can also get evidence from the Sheffield job or take the ferry to Belfast for Mae’s invoices. One of those leads is enough.',30,543,423,13.5,17.5,cap=3)
    text('03    /    ASK MAGS FIRST',500,406,17,'sign',yellow)
    count=graph['phones']
    lines(f'Between jobs, walk to one of the {count} red phone boxes. Ask Mags to speak or agree to keep the call private. In Wick, a third reply appears if you have proof and she wants to go on air. A broadcast unlocks After Hours on 89.1.',500,429,428,13.5,17.5,cap=5)
    text('04    /    FIND AN OLD CALL',500,520,17,'sign',yellow)
    lines('Open Tape box from Pause or press N. Left and Right switch between Leads and Calls. Use E or Cross to set a route or replay the captions. T or Square toggles them here.',500,543,428,13.5,17.5,cap=3)
    end(5,'Dialogue appears in print. On the road, press T or D-pad left to change the music. Your road book keeps your choices.')

def forecourt():
    begin(6)
    text('TWO PIPS FOR A LIFT',29,103,46,'tower')
    text('OFF DUTY     /     FORECOURTS',930,94,14,'sign',yellow,'right')
    portrait(10,30,122,93)
    text('MAZ    /    TIN CAN',140,143,15,'sign',teal)
    lines('“Going towards Exeter? The flowers got on the train. I didn’t.”',140,171,298,16.2,20,cream,3,'bold')
    lines('Stop on the forecourt between jobs. Leave room on the left. Tap B or L1 twice, a second apart. Wait for your passenger to buckle up. Give two more pips at the next stop. A clean trip earns one free repair.',30,240,420,13.5,18,cap=4)
    for j,(label,x) in enumerate([('RIDER',30),('MEET AT',118),('DRIVE TO',292)]):
        text(label,x,331,12,'sign',teal)
    for i,lift in enumerate(graph['lifts']):
        y=341+i*30
        box(30,y,415,.7,thin)
        text(lift['name'],30,y+20,14,'bold',yellow,limit=83)
        text(lift['pick'],118,y+20,13,'sign',cream,limit=166)
        text(lift['drop'],292,y+20,13,'sign',cream,limit=150)
    lines('Mags travels after your first broadcast. Take the Midge or another passenger car. A van works too.',30,548,420,13.5,17.5,soft,cap=3)
    pg.drawImage(str(root/'Reports/hard-shoulder/workshop/hatch-paint.png'),485,H-122-250,445,250,mask='auto')
    box(485,372,445,2,teal)
    text('FROM THE DRIVER’S SEAT',485,406,24,'tower',teal)
    lines('E or Cross opens the workshop and pays for the selected work. Up and Down pick a job. Left and Right preview paint or wheels. C or R1 changes the view. Esc or Circle leaves. Vouchers pay for repairs automatically.',485,429,445,13.5,17.5,cap=4)
    text('ON FOOT    /    BLACKBIRD SALVAGE',485,522,24,'tower',teal)
    lines('Take Bev’s order, match the number plate and shake the patrol before you deliver. Every dent costs you money. The job stays open if you change cars.',485,545,445,13.5,17.5,cap=3)
    end(6,'Look for Bev at '+'  /  '.join(graph['depots'])+'.')

first()
overview()
work()
islands()
air()
forecourt()
pg.save()
doc=PdfReader(output)
assert len(doc.pages)==len(doc.outline)==len(pages)
for page in doc.pages:
    links = [doc.get_page_number(a.get_object()['/Dest'][0].get_object()) + 1 for a in page['/Annots']]
    assert links[:len(pages)] == list(range(1,len(pages)+1)) and set(links)==set(range(1,len(pages)+1))
content=' '.join(page.extract_text() for page in doc.pages)
assert all(j['name'] in content for j in jobs.values())
assert all(p['name'] in content for p in ports.values())
assert len(graph['lifts'])==6 and all(l['name'] in content and l['drop'] in content for l in graph['lifts'])
assert len(graph['depots'])==5 and all(place in content for place in graph['depots'])
print('Verified sixteen jobs, three ports, six lifts, five depots and all 36 navigation tabs.')
