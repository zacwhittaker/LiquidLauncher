import struct,zipfile,json
u=lambda i:struct.pack('>H',i)
w=lambda i:struct.pack('>I',i)
pool=[]
def cp(x):
 if x not in pool:pool.append(x)
 return u(pool.index(x)+1)
def t(s):return cp(b'\1'+u(len(s))+s.encode())
def c(s):return cp(b'\7'+t(s))
def ref(tag,o,n,d):return cp(bytes([tag])+c(o)+cp(b'\x0c'+t(n)+t(d)))
def api(o,n,d,count=1):return b'\xb9'+ref(11,o,n,d)+bytes([count,0])
def invoke(o,n,d,op=182):return bytes([op])+ref(10,o,n,d)
def field(o,n,d,op=180):return bytes([op])+ref(9,o,n,d)
D=lambda x:'L'+x+';'
def call(o,n,d):return invoke(o,n,d,184)
def get(o,n):return field(o,n,D(o),178)
def dbl(x):return b'\x14'+wide(x)
def wide(x):
 v=b'\6'+struct.pack('>d',x)
 if v not in pool:pool.extend([v,b''])
 return u(pool.index(v)+1)
def ann(n,**kv):return t(D('org/spongepowered/asm/mixin/'+n))+u(len(kv))+b''.join(t(k)+v for k,v in kv.items())
def attr(n,v):return t(n)+w(len(v))+v
def annotations(v,visible=True):return attr('Runtime'+('Visible' if visible else 'Invisible')+'Annotations',u(1)+v)
def method(n,desc,code,anno=b'',flags=9):
 return u(flags)+t(n)+t(desc)+u(1+bool(anno))+attr('Code',u(24)+u(16)+w(len(code))+code+u(0)*2)+anno
files={}
def finish(name,methods,mix=None):
 h=u(1057 if mix else 33)+c(name)+c('java/lang/Object')+u(0)*2+u(len(methods))+b''.join(methods)
 h+=u(1)+annotations(ann('Mixin',value=b'[\0\1c'+t(D(mix)),remap=b'Z'+cp(b'\3'+w(0))),False) if mix else u(0)
 files[name+'.class']=bytes.fromhex('cafebabe0000')+u(52 if mix else 49)+u(len(pool)+1)+b''.join(pool)+h
 pool.clear()
def redirect(cls,target,source,owner,methodname,desc,handler,loads):
 at=ann('injection/At',value=b's'+t('INVOKE'),target=b's'+t(D(owner)+methodname+desc))
 a=ann('injection/Redirect',method=b'[\0\1s'+t(source),at=b'@'+at,remap=b'Z'+cp(b'\3'+w(0)),require=b'I'+cp(b'\3'+w(1)))
 code=loads+call(H,cls,handler)+b'\xb0' if handler[-1]!='Z' else loads+call(H,cls,handler)+b'\xac'
 finish(root+'mixin/'+cls,[method('slabfix$'+cls,handler,code,annotations(a),2)],target)
root='uk/zac/slabfix/'
H=root+'SlabBridge'
mc='net/minecraft/'
lb='net/ccbluex/liquidbounce/'
sc=lb+'features/module/modules/world/scaffold/'
tf=lb+'utils/block/targetfinding/'
M=mc+'client/Minecraft';P=mc+'client/player/LocalPlayer';L=mc+'client/multiplayer/ClientLevel'
B=mc+'core/BlockPos';F=mc+'core/Direction';V=mc+'world/phys/Vec3'
bl=mc+'world/level/block/'
S=bl+'state/BlockState';A=bl+'SlabBlock';pr=bl+'state/properties/';ST=pr+'SlabType'
I=mc+'world/item/ItemStack';T=tf+'BlockPlacementTarget';O=tf+'BlockPlacementTargetFindingOptions'
R=lb+'utils/aiming/data/Rotation'
stand='('+D(mc+'world/level/BlockGetter')+D(B)+D(mc+'world/entity/Entity')+D(F)+')Z'
valid='('+D(S)+stand[1:]
plan='('+D(B)+D(O)+')'+D(T)
redirect('AcceptSlab',sc+'ScaffoldBlockItemSelection','isValidBlock',S,'entityCanStandOnFace',stand,valid,b'\x2b\x2c\x2d\x19\4\x19\5')
redirect('PlaceSlab',sc+'techniques/ScaffoldNormalTechnique','findPlacementTarget',tf+'TargetFindingKt','findBestBlockPlacementTarget',plan,plan,b'\x2b\x2c')
class Code:
 def __init__(self):self.buf=bytearray();self.labels={};self.refs=[]
 def add(self,b):self.buf.extend(b)
 def test(self,op,label):self.refs.append((len(self.buf),label));self.add(bytes([op,0,0]))
 def label(self,k):self.labels[k]=len(self.buf)
 def done(self):
  for i,k in self.refs:self.buf[i+1:i+3]=struct.pack('>h',self.labels[k]-i)
  return self.buf
isSlab=invoke(S,'getBlock','()'+D(bl+'Block'))+b'\xc1'+c(A)
q=Code();q.add(b'\x2a'+isSlab);q.test(153,'vanilla');q.add(b'\4\xac');q.label('vanilla')
q.add(b'\x2a\x2b\x2c\x2d\x19\4'+invoke(S,'entityCanStandOnFace',stand)+b'\xac')
methods=[method('AcceptSlab',valid,q.done())]
q=Code();a=q.add
instance=call(M,'getInstance','()'+D(M))
a(instance+field(M,'player',D(P))+b'\x4d\x2c');q.test(198,'none')
a(instance+field(M,'level',D(L))+b'\x4e\x2d');q.test(198,'none')
# Only take control for a slab in the player's main hand.
a(b'\x2c'+invoke(P,'getMainHandItem','()'+D(I))+call(lb+'utils/item/ItemExtensionsKt','getBlock','('+D(I)+')'+D(bl+'Block'))+b'\xc1'+c(A))
q.test(154,'bridge')
a(b'\x2a\x2b'+call(tf+'TargetFindingKt','findBestBlockPlacementTarget',plan)+b'\xb0')
q.label('bridge')
coord=lambda axis:b'\x2c'+invoke(P,'get'+axis,'()D')
a(coord('X')+coord('Y')+dbl(.25)+b'\x67'+coord('Z')+call(B,'containing','(DDD)'+D(B))+b'\x3a\4')
state=invoke(L,'getBlockState','('+D(B)+')'+D(S))
a(b'\x2d\x19\4'+state+invoke(S,'isAir','()Z'));q.test(153,'none')
# Require feet at a slab surface. Half height -> bottom. Integral -> top.
a(coord('Y')+b'\x19\4'+invoke(B,'getY','()I')+b'\x87\x67\x39\5')
for kind,height in [('BOTTOM',.5),('TOP',1.)]:
 a(b'\x18\5'+dbl(height)+b'\x67'+call('java/lang/Math','abs','(D)D')+dbl(.001)+b'\x98');q.test(157,'skip'+kind)
 a(get(ST,kind)+b'\x3a\7'+dbl(height-.75)+b'\x39\x08');q.test(167,'search')
 q.label('skip'+kind)
q.label('none');a(b'\1\xb0')
q.label('search')
for side,face,x,z in [('EAST','WEST',.5,0),('WEST','EAST',-.5,0),('NORTH','SOUTH',0,-.5),('SOUTH','NORTH',0,.5)]:
 a(b'\x19\4'+get(F,side)+invoke(B,'relative','('+D(F)+')'+D(B))+b'\x3a\x0a')
 a(b'\x2d\x19\x0a'+state+b'\x3a\x0b\x19\x0b'+isSlab);q.test(153,side)
 a(b'\x19\x0b'+field(A,'TYPE',D(pr+'EnumProperty'),178)+invoke(S,'getValue','('+D(pr+'Property')+')Ljava/lang/Comparable;')+b'\x19\7');q.test(166,side)
 a(b'\x19\4'+call(V,'atCenterOf','('+D(mc+'core/Vec3i')+')'+D(V))+dbl(x)+b'\x18\x08'+dbl(z)+invoke(V,'add','(DDD)'+D(V))+b'\x3a\x0c')
 a(b'\xbb'+c(T)+b'\x59\x19\x0a\x19\4'+get(F,face)+b'\x19\x0c\x18\5'+dbl(.5)+b'\x67\x19\4'+invoke(B,'getY','()I')+b'\x87\x63')
 a(field(R,'Companion',D(R+'$Companion'),178)+b'\x19\x0c\x2c'+invoke(P,'getEyePosition','()'+D(V))+invoke(R+'$Companion','lookingAt','('+D(V)*2+')'+D(R)))
 a(invoke(T,'<init>','('+D(B)*2+D(F)+D(V)+'D'+D(R)+')V',183)+b'\xb0')
 q.label(side)
a(b'\1\xb0')
methods.append(method('PlaceSlab',plan,q.done()))
finish(H,methods)
files['fabric.mod.json']=json.dumps(dict(schemaVersion=1,id='slabfix',name='Scaffold Slab Fix',version='1.0.0',environment='client',mixins=['slabfix.mixins.json'],depends={'minecraft':'26.3','liquidbounce':'0.43.0','fabricloader':'>=0.18.0'}))
files['slabfix.mixins.json']=json.dumps(dict(required=True,package='uk.zac.slabfix.mixin',compatibilityLevel='JAVA_21',client=['AcceptSlab','PlaceSlab'],injectors=dict(defaultRequire=1)))
with zipfile.ZipFile('ScaffoldSlabFix-26.3.jar','w',8) as out:
 for k,v in files.items():out.writestr(k,v)
 out.write(__file__,'source/slab.py')
