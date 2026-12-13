-- vila_layout.lua — organiza a vila (plano de distribuição): roda na barra de comandos do Studio (Edit).
-- Sem comentários de linha no meio do código: o arquivo é achatado numa linha só antes de colar.
-- Busca guiada: cada peça procura o lugar plano mais perto do alvo do plano, sem encostar em nada.
local W=workspace
local SS=game:GetService('ServerStorage')
local MG=14
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={W.Terrain}
local bad={Water=true,Sand=true,Mud=true}
local function gy(x,z) local r=W:Raycast(Vector3.new(x,600,z),Vector3.new(0,-900,0),rp) if r and not bad[r.Material.Name] and r.Normal.Y>=0.8 then return r.Position.Y end return nil end
local function gyAny(x,z) local r=W:Raycast(Vector3.new(x,600,z),Vector3.new(0,-900,0),rp) return r and r.Position.Y or 0 end
local placed={}
local byName={}
local function inBox(b,p,m) local l=b.cf:PointToObjectSpace(Vector3.new(p.X,b.cf.Y,p.Z)) return l.X>b.x0-m and l.X<b.x1+m and l.Z>b.z0-m and l.Z<b.z1+m end
local function pts(cf,x0,x1,z0,z1,st) local t={} local x=x0 while x<=x1+0.01 do local z=z0 while z<=z1+0.01 do t[#t+1]=cf:PointToWorldSpace(Vector3.new(x,0,z)) z+=st end x+=st end return t end
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local tw=W.TorreDoMago local tcf=tw:GetPivot()
placed[#placed+1]={cf=CFrame.new(tcf.X,0,tcf.Z),x0=-48,x1=48,z0=-48,z1=48,solid=true,n='TorreDoMago'}
byName.TorreDoMago=placed[#placed]
placed[#placed+1]={cf=CFrame.new(-1019.5,0,-182.5),x0=-71,x1=71,z0=-75,z1=75,n='Inicio'}
local su=W.Map:FindFirstChild('Biblioteca_Sussurros',true)
if su then local c,s=su:GetBoundingBox() placed[#placed+1]={cf=CFrame.new(c.X,0,c.Z),x0=-s.X/2,x1=s.X/2,z0=-s.Z/2,z1=s.Z/2,solid=true,n='Sussurros'} end
for _,n in {'CasaPequena2','CasaPequena3'} do if not W:FindFirstChild(n) then local c=W.CasaPequena:Clone() c.Name=n c.Parent=W end end
local P=Vector3.new(-1200,0,-140)
local CP={-32,32,-34,24}
local I={
{n='Masmorra',t=Vector2.new(-1051,-346),v=8},
{n='Praca',box={-35,35,-35,35},t=Vector2.new(-1200,-140),v=4,bottom=-6,R=40},
{n='Igreja',box={-42,46,-56,44},t=Vector2.new(-1205,-268),v=7,yaw=math.pi},
{n='Biblioteca',box={-80,68,-56,48},t=Vector2.new(-1345,-252),v=8,yaw=math.pi},
{n='Guilda',box={-72,68,-50,40},t=Vector2.new(-1110,-360),v=7},
{n='Ferreiro',box={-34,32,-30,40},t=Vector2.new(-1192,-42),v=6},
{n='Horta',box={-35,35,-42,32},t=Vector2.new(-1088,-22),v=4,away=true,bottom=-3},
{n='CasaGrande',box={-60,64,-38,38},t=Vector2.new(-1395,-110),v=7},
{n='CasaMedia',box={-48,44,-34,30},t=Vector2.new(-1375,-5),v=6},
{n='CasaPequena',box=CP,t=Vector2.new(-1320,85),v=6},
{n='CasaPequena2',box=CP,t=Vector2.new(-1245,120),v=6},
{n='CasaPequena3',box=CP,t=Vector2.new(-1165,112),v=6},
}
local ma=W.Map:FindFirstChild('Masmorra_EsgotosDoPorto',true)
local ex={W.Terrain,W.IlhaCeleste,W.TorreDoMago,W:FindFirstChild('MarDeNuvens')} if ma then ex[#ex+1]=ma end for _,it in I do local m=W:FindFirstChild(it.n) if m then ex[#ex+1]=m end end for _,n in {'Caminhos','VilaAdornos','PosteTocha','Cerca','MuroPedra','Carroca'} do local m=W:FindFirstChild(n) if m then ex[#ex+1]=m end end
local op=OverlapParams.new() op.FilterType=Enum.RaycastFilterType.Exclude op.FilterDescendantsInstances=ex
local function clear(cf,b,mn,mx) local c=cf:PointToWorldSpace(Vector3.new((b[1]+b[2])/2,0,(b[3]+b[4])/2)) local hits=W:GetPartBoundsInBox(CFrame.new(c.X,(mn+mx)/2+30,c.Z)*(cf-cf.Position),Vector3.new(b[2]-b[1],mx-mn+56,b[4]-b[3]),op) for _,h in hits do if h.Transparency<1 or h.CanCollide then return false end end return true end
for _,it in I do
 local m=(it.n=='Masmorra') and ma or W:FindFirstChild(it.n)
 if not m then print('L1| falta '..it.n) continue end
 local b=it.box local fixed=nil local c0,s0
 if it.n=='Masmorra' then c0,s0=m:GetBoundingBox() b={-s0.X/2,s0.X/2,-s0.Z/2,s0.Z/2} local _,ry=c0:ToEulerAnglesYXZ() fixed=ry end
 local best,bs
 for pass=1,3 do
  local R=(it.R or 64)*pass local V=it.v+(pass-1)*2
  for dx=-R,R,8 do for dz=-R,R,8 do if dx*dx+dz*dz<=R*R then
   local x,z=it.t.X+dx,it.t.Y+dz
   local d=P-Vector3.new(x,0,z)
   local a0
   if fixed then a0=fixed elseif it.yaw then a0=it.yaw elseif it.n=='Praca' then a0=math.pi else a0=math.atan2(-d.X,-d.Z)+(it.away and math.pi or 0) end
   for _,da in ((fixed or it.yaw or it.n=='Praca') and {0} or {0,0.2,-0.2}) do
    local cf=CFrame.new(x,0,z)*CFrame.Angles(0,a0+da,0)
    local ok=true
    local pp=pts(cf,b[1],b[2],b[3],b[4],8)
    for _,p in pp do for _,o in placed do if inBox(o,p,MG) then ok=false break end end if not ok then break end end
    local mn,mx=1e9,-1e9
    if ok then for _,p in pp do local y=gy(p.X,p.Z) if not y then ok=false break end mn=math.min(mn,y) mx=math.max(mx,y) end end
    if ok and mx-mn<=V then local s=math.sqrt(dx*dx+dz*dz)+(mx-mn)*6+math.abs(da)*25 if (not bs or s<bs) and clear(cf,b,mn,mx) then bs=s best={cf=cf,mn=mn,mx=mx} end end
   end
  end end end
  if best then break end
 end
 if not best then print('L1| '..it.n..' SEM LUGAR') continue end
 local cf=best.cf
 if fixed then
  local og=gyAny(c0.X,c0.Z)
  m:PivotTo(m:GetPivot()+Vector3.new(cf.X-c0.X,best.mx-og,cf.Z-c0.Z))
 elseif it.bottom then
  m:PivotTo(cf) local bc,bsz=m:GetBoundingBox() m:PivotTo(cf+Vector3.new(0,best.mx+0.1+it.bottom-(bc.Y-bsz.Y/2),0))
 else
  m:PivotTo(cf+Vector3.new(0,best.mx+0.3,0))
 end
 placed[#placed+1]={cf=cf,x0=b[1],x1=b[2],z0=b[3],z1=b[4],solid=true,n=it.n,away=it.away}
 byName[it.n]=placed[#placed]
 if it.n=='Praca' then P=Vector3.new(cf.X,0,cf.Z) end
 local _,ry=cf:ToEulerAnglesYXZ()
 print(string.format('L1| %s %.1f %.1f yaw %.3f var %.1f',it.n,cf.X,cf.Z,ry,best.mx-best.mn))
end
for _,n in {'Praca','Horta','CasaPequena2','CasaPequena3'} do local m=W:FindFirstChild(n) if m then for _,p in m:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true end end end end
local col={Pedra=1,Cantaria=1,Madeira=1,Tabuas=1,Telhado=1,Terra=1,Calcamento=1,Reboco=1,Celeiro=1}
local function setcol(m) for _,p in m:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true local k=p.Name:match('__(.+)$') or '' if k:sub(1,3)=='FX_' then p.Transparency=1 p.CanCollide=false p.CanQuery=false p.CanTouch=false elseif col[k] then p.CanCollide=true pcall(function() p.CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition end) else p.CanCollide=false end end end end
setcol(W.Praca) setcol(W.Horta)
local old=W:FindFirstChild('Caminhos') if old then for _,p in old:GetChildren() do local q=p.Position local w=p.Size.X local rg=Region3.new(Vector3.new(q.X-w*0.6,q.Y-6,q.Z-w*0.6),Vector3.new(q.X+w*0.6,q.Y+4,q.Z+w*0.6)):ExpandToGrid(4) W.Terrain:ReplaceMaterial(rg,4,Enum.Material.Ground,Enum.Material.Grass) end old:Destroy() end
local Cam=Instance.new('Model') Cam.Name='Caminhos' Cam.Parent=W
local Ad=W:FindFirstChild('VilaAdornos') if Ad then Ad:Destroy() end
Ad=Instance.new('Folder') Ad.Name='VilaAdornos' Ad.Parent=W
local tex local cp=W.Praca:FindFirstChild('Praca__Calcamento') if cp then local sa=cp:FindFirstChildOfClass('SurfaceAppearance') tex=(cp.TextureID~='' and cp.TextureID) or (sa and sa.ColorMap) end
local function inSolid(p,m) for _,o in placed do if o.solid and inBox(o,p,m) then return true end end return false end
local function seg(a,b,w)
 local mid=(a+b)/2 if (flat(mid)-P).Magnitude<33 then return end
 if inSolid(mid,0.5) then return end
 local dir=flat(b-a) if dir.Magnitude<0.1 then return end dir=dir.Unit local sd=Vector3.new(-dir.Z,0,dir.X)
 local function h(p) local y=-1e9 for _,k in {-0.5,0,0.5} do y=math.max(y,gyAny(p.X+sd.X*w*k,p.Z+sd.Z*w*k)) end return y end
 local A=Vector3.new(a.X,h(a)+0.2,a.Z) local B=Vector3.new(b.X,h(b)+0.2,b.Z)
 local pt=Instance.new('Part') pt.Name='Calcamento' pt.Anchored=true pt.CanCollide=false pt.CanQuery=false pt.CanTouch=false pt.CastShadow=false pt.Material=Enum.Material.Cobblestone pt.Color=Color3.fromRGB(146,142,134)
 pt.Size=Vector3.new(w,1,(B-A).Magnitude+1.4) pt.CFrame=CFrame.lookAt((A+B)/2,B)*CFrame.new(0,-0.5,0) pt.Parent=Cam
 if tex then pt.Material=Enum.Material.SmoothPlastic local t=Instance.new('Texture') t.Texture=tex t.Face=Enum.NormalId.Top t.StudsPerTileU=14 t.StudsPerTileV=14 t.Color3=Color3.fromRGB(196,192,184) t.Parent=pt end local mm=(A+B)/2 local rg=Region3.new(Vector3.new(mm.X-w*0.6,mm.Y-6,mm.Z-w*0.6),Vector3.new(mm.X+w*0.6,mm.Y+4,mm.Z+w*0.6)):ExpandToGrid(4) for _,gm in {Enum.Material.Grass,Enum.Material.LeafyGrass} do W.Terrain:ReplaceMaterial(rg,4,gm,Enum.Material.Ground) end
end
local function bez(a,c,b) local n=math.max(4,math.floor((b-a).Magnitude/3)) local t={} for i=0,n do local u=i/n t[#t+1]=a*(1-u)^2+c*(2*u*(1-u))+b*(u*u) end return t end
local function cr(ps) local out={} for i=1,#ps-1 do local p0=ps[math.max(1,i-1)] local p1=ps[i] local p2=ps[i+1] local p3=ps[math.min(#ps,i+2)] local n=math.max(2,math.floor((p2-p1).Magnitude/3)) for j=0,n-1 do local u=j/n out[#out+1]=0.5*((2*p1)+(p2-p0)*u+(2*p0-5*p1+4*p2-p3)*(u*u)+(3*p1-p0-3*p2+p3)*(u*u*u)) end end out[#out+1]=ps[#ps] return out end
local function door(n) local o=byName[n] if not o then return nil end if o.away then return o.cf:PointToWorldSpace(Vector3.new(2,0,o.z1+5)) end return o.cf:PointToWorldSpace(Vector3.new((o.x0+o.x1)/2,0,o.z0-5)) end
local function exitTo(q) return P+(flat(q)-P).Unit*33 end
local roads={}
local function spur(q,w,bend) if not q then return end local s=exitTo(q) local d=q-s local pr=Vector3.new(-d.Z,0,d.X).Unit roads[#roads+1]={w=w,p=bez(s,(s+q)/2+pr*d.Magnitude*bend,q)} end
spur(door('Igreja'),10,0.08) spur(door('Biblioteca'),9,0.16) spur(door('Guilda'),9,-0.14) spur(door('Ferreiro'),9,0.12) spur(door('Horta'),8,-0.18) spur(door('CasaMedia'),9,0.1)
spur(Vector3.new(-1092,0,-170),11,0.1)
local tl=flat(tcf.LookVector).Unit local td=Vector3.new(tcf.X,0,tcf.Z)+tl*54
do local s=exitTo(td) local d=td-s local pr=Vector3.new(-d.Z,0,d.X).Unit roads[#roads+1]={w=9,p=cr({s,s+d*0.34+pr*24,s+d*0.67-pr*24,td})} end
do local hs={'CasaGrande','CasaPequena','CasaPequena2','CasaPequena3'} local ps={} local d1=door(hs[1]) if d1 then ps[#ps+1]=exitTo(d1) end for _,n in hs do local d=door(n) if d then ps[#ps+1]=d end end if #ps>=3 then roads[#roads+1]={w=11,p=cr(ps),rua=true} end end
for _,r in roads do for i=1,#r.p-1 do seg(r.p[i],r.p[i+1],r.w) end end
local SV=SS:FindFirstChild('VilaModelos') or Instance.new('Folder') SV.Name='VilaModelos' SV.Parent=SS
local T={} for _,n in {'PosteTocha','Cerca','MuroPedra','Carroca'} do local m=W:FindFirstChild(n) if m then m.Parent=SV end T[n]=SV:FindFirstChild(n) end
local function put(tn,pos,look,sink)
 local t=T[tn] if not t then return end local c=t:Clone() setcol(c)
 local cf=CFrame.lookAt(pos,pos+look) c:PivotTo(cf) local bc,bsz=c:GetBoundingBox() c:PivotTo(cf+Vector3.new(0,gyAny(pos.X,pos.Z)-(sink or 0.3)-(bc.Y-bsz.Y/2),0)) c.Parent=Ad return c
end
local luz=T.PosteTocha and T.PosteTocha:FindFirstChild('PosteTocha__Luz')
local sg=1 if luz then sg=(T.PosteTocha:GetPivot():PointToObjectSpace(luz.Position).X>=0) and 1 or -1 end
local nl,nf=0,0
for ri,r in roads do
 local acc=0 local side=1 local last=nil
 for i=2,#r.p do
  local a,b=r.p[i-1],r.p[i] acc+=(b-a).Magnitude
  local dir=flat(b-a) if dir.Magnitude>0.1 then dir=dir.Unit local sd=Vector3.new(-dir.Z,0,dir.X)
   if acc>=34 then local q=b+sd*side*(r.w/2+2.5) if (flat(q)-P).Magnitude>38 and not inSolid(q,3) then local Rr=-sd*side*sg put('PosteTocha',q,Vector3.yAxis:Cross(Rr)) nl+=1 acc=0 side=-side end end
   if r.rua and i%4==0 then local q=b-sd*(r.w/2+4) local inner=(flat(q)-P).Magnitude<(flat(b)-P).Magnitude if inner then q=b+sd*(r.w/2+4) end if (flat(q)-P).Magnitude>40 and not inSolid(q,4) and not (last and (q-last).Magnitude<11) then put('Cerca',q,Vector3.yAxis:Cross(dir)) nf+=1 last=q end end
  end
 end
end
local function nearDoor(n,dx,dz,tn,yaw) local o=byName[n] if not o then return end local q=o.cf:PointToWorldSpace(Vector3.new(dx,0,dz)) if not inSolid(q,1) then put(tn,q,o.cf:VectorToWorldSpace(Vector3.new(math.sin(yaw),0,-math.cos(yaw)))) end end
nearDoor('Ferreiro',22,-40,'Carroca',1.2) nearDoor('Guilda',-58,-60,'Carroca',-0.6) nearDoor('Igreja',-34,-64,'MuroPedra',0) nearDoor('Igreja',38,-64,'MuroPedra',0)
print('L1| caminhos',#Cam:GetChildren(),'postes',nl,'cercas',nf)
for _,o in placed do if o.n then local _,ry=o.cf:ToEulerAnglesYXZ() print(string.format('V1|Z %s %.1f %.1f %.4f %.0f %.0f %.0f %.0f',o.n,o.cf.X,o.cf.Z,ry,o.x0,o.x1,o.z0,o.z1)) end end
for _,r in roads do local s={} for i=1,#r.p,3 do s[#s+1]=string.format('%.0f %.0f',r.p[i].X,r.p[i].Z) end s[#s+1]=string.format('%.0f %.0f',r.p[#r.p].X,r.p[#r.p].Z) print('V1|P '..r.w..' '..table.concat(s,' ')) end
