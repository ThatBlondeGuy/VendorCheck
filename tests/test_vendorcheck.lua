-- Mock harness: lua5.1 tests/test_vendorcheck.lua VendorCheck.lua
local now=100 function GetTime() return now end
function time() return 1000000 end MenuResponse={CloseAll="close"}
NUM_BAG_SLOTS=0
-- id: name, quality, sell, class, auction, age
local I={[1]={"Cheap",1,150,7,200,0},[2]={"Rich",1,100,7,500,0},[3]={"Under",1,100,7,80,1},[4]={"Epic",4,100,4,100,0},
[5]={"QuestThing",1,100,7,100,0},[6]={"Needed",1,100,7,100,0},[7]={"Stale",1,100,7,100,9},[8]={"Unknown",1,100,7,nil,nil},
[9]={"Bound",2,0,4,100,0},[10]={"NoValue",1,0,7,100,0},[11]={"A1",1,100,7,101,0},[12]={"A2",1,100,7,102,0},[13]={"A3",1,100,7,103,0},[14]={"A4",1,100,7,104,0},[15]={"A5",1,100,7,105,0},[16]={"QClass",1,100,12,100,0},[17]={"Edge",1,100,7,140,0}}
I[5][4]=12
local bag={} local function put(slot,id,n) bag[slot]={hyperlink="l"..id,itemID=id,stackCount=n or 1,isBound=id==9,iconFileID=1} end
local order={1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17} for s,id in ipairs(order) do put(s,id) end put(20,3,4)
local used={}
C_Container={GetContainerNumSlots=function() return 24 end,GetContainerItemInfo=function(_,s) return bag[s] end,UseContainerItem=function(_,s) used[#used+1]=bag[s].hyperlink bag[s]=nil end}
local function id(l) return tonumber(l:sub(2)) end
SUB={} function GetItemInfo(l) local i=I[id(l)] return i[1],l,i[2],0,0,0,0,0,id(l)==24 and "INVTYPE_BODY" or "",0,i[3],i[4],SUB[id(l)] or 0 end
function GetCoinTextureString(c) return c.."c" end
function GetItemIcon() return 1 end
function GetItemInfoInstant(i) local d=I[i] if d then return i,"","","",1,d[4],SUB[i] or 0 end end
local cursor,cleared function GetCursorInfo() if cursor then return "item",cursor,"l"..cursor end end function ClearCursor() cleared=true cursor=nil end
local combat,openedCategory,registered function InCombatLockdown() return combat end
Settings={RegisterCanvasLayoutCategory=function(p,n) return {GetID=function() return 7 end,panel=p} end,RegisterAddOnCategory=function() registered=true end,RegisterCanvasLayoutSubcategory=function(parent,page,name) assert(parent.GetID and name=="Never list") subPage=page return {} end,OpenToCategory=function(i) openedCategory=i end}
de={} Auctionator={API={v1={GetDisenchantPriceByItemLink=function(_,l) return de[id(l)] end,GetAuctionPriceByItemLink=function(_,l) return I[id(l)][5] end,GetAuctionAgeByItemLink=function(_,l) return I[id(l)][6] end}}}
C_QuestLog={GetNumQuestLogEntries=function() return 1 end,GetInfo=function() return {questID=1} end,GetQuestObjectives=function() return {{type="item",text="0/5 Needed"}} end}
local tickers={} C_Timer={NewTicker=function(_,f) local t={f=f,live=true} t.Cancel=function() t.live=false end tickers[#tickers+1]=t return t end}
local function tick() for _=1,50 do local any for _,t in ipairs(tickers) do if t.live then t.f() any=true end end if not any then return end end end
local events
local function widget()
 local w={scripts={},shown=true,reg={}}
 return setmetatable(w,{__index=function(_,k)
  if k=="CreateFontString" or k=="CreateTexture" then return function() return widget() end end
  if k=="SetScript" then return function(s,n,f) s.scripts[n]=f end end
  if k=="RegisterEvent" then return function(s,e) s.reg[e]=true end end
  if k=="UnregisterEvent" then return function(s,e) s.reg[e]=nil end end
  if k=="SetText" then return function(s,v) rawset(s,"value",v) end end
  if k=="Show" then return function(s) s.shown=true end end
  if k=="Hide" then return function(s) s.shown=false end end
  if k=="SetHeight" then return function(s,v) rawset(s,"height",v) end end
 if k=="SetPoint" then return function(s,...) rawset(s,"point",{...}) end end
  if k=="SetDefaultText" then return function(s,v) rawset(s,"default",v) end end
  if k=="SetEnabled" then return function(s,v) rawset(s,"enabled",v) end end
  if k=="SetNormalTexture" then return function(s,v) rawset(s,"normal",v) end end
  if k=="SetChecked" then return function(s,v) rawset(s,"checked",v) end end
  if k=="GetChecked" then return function(s) return rawget(s,"checked") end end
  if k=="SetDesaturated" then return function(s,v) rawset(s,"grey",v) end end
  if k=="SetupMenu" then return function(s,g) s.generator=g s:GenerateMenu() end end
  if k=="GenerateMenu" then return function(s) local radios={} s.generator(s,{CreateRadio=function(_,label,isSel,pick,data) radios[#radios+1]={label=label,isSelected=isSel,pick=pick,data=data} end})
    s.radios=radios s.value=nil for _,r in ipairs(radios) do if r.isSelected(r.data) then assert(not s.value) s.value=r.label end end end end
  if k=="SetTexCoord" then return function(s,...) rawset(s,"coords",{...}) end end
  if k=="SetShown" then return function(s,v) s.shown=v end end
  if k=="IsShown" then return function(s) return s.shown end end
  if k=="CloseButton" then local c=widget() rawset(w,"CloseButton",c) return c end
  if k:match("^%u") then return function() end end
 end})
end
all={} function CreateFrame(_,name) local w=widget() all[#all+1]=w if name then _G[name]=w end events=events or w return w end
UIParent={} MerchantFrame=widget() GameTooltip=widget() SlashCmdList={} local say=print print=function() end
dofile(arg[1])
who="Tester" function UnitName() return who,surname end function GetRealmName() return "Realm" end
-- After a login, VendorCheckDB points at this character's live settings; ACCOUNT is the whole saved table.
local function ev(e) events.scripts.OnEvent(events,e) if e=="PLAYER_LOGIN" then ACCOUNT=VendorCheckDB VendorCheckDB=ACCOUNT.chars[who.."-Realm"] end end
VendorCheckDB={minTotal=0,confirm="valuable"}
ev("PLAYER_LOGIN") assert(not events.reg.BAG_UPDATE_DELAYED)
ev("MERCHANT_SHOW") local w=VendorCheckFrame assert(w.shown and events.reg.BAG_UPDATE_DELAYED)
local function names() local o={} for _,r in ipairs(w.rows) do if r.shown and not r.entry.quests then o[#o+1]=r.entry.name end end return table.concat(o,",") end
assert(names()=="Under,A1,A2,A3,A4",names()) assert(w.rows[1].count.value==5 and w.rows[1].gap.value=="|cff40ff40-20%|r",w.rows[1].gap.value)
assert(w.rows[2].gap.value=="|cffff4040+1%|r",w.rows[2].gap.value)
assert(w.more.value=="3 more after these",w.more.value) -- A5, Cheap(+33), Edge(+40)
-- clicks right after rows appear are ignored
w.rows[1].sell.scripts.OnClick() tick() assert(#used==0) now=now+1
-- sells both stacks of the one item, then refills
w.rows[1].sell.scripts.OnClick() tick() assert(table.concat(used,",")=="l3,l3",table.concat(used,",")) assert(names()=="A1,A2,A3,A4,A5",names())
used={} w.sellAll.scripts.OnClick() tick() assert(#used==0) now=now+1
-- moved item is never sold
local moved=bag[11] bag[11]={hyperlink="l2",itemID=2,stackCount=1} w.sellAll.scripts.OnClick() tick()
assert(table.concat(used,",")=="l12,l13,l14,l15",table.concat(used,",")) assert(names()=="Cheap,Edge",names())
-- closing the vendor mid-sale stops at once
now=now+1 put(5,11) put(6,12) ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() assert(#used==1)
MerchantFrame.shown=false tick() assert(#used==1) MerchantFrame.shown=true
ev("MERCHANT_CLOSED") assert(not w.shown and not events.reg.BAG_UPDATE_DELAYED) used={} w.sellAll.scripts.OnClick() now=now+1 w.sellAll.scripts.OnClick() assert(#used==0)
-- threshold, never, close, off
ev("MERCHANT_SHOW") now=now+1 local before=names() local function step(l) end
VendorCheckDB.percent=30 ev("BAG_UPDATE_DELAYED") assert(not names():find("Cheap"),names()) VendorCheckDB.percent=40 ev("BAG_UPDATE_DELAYED") assert(names():find("Cheap"))
now=now+1 local first=w.rows[1].entry w.rows[1].never.scripts.OnClick() assert(VendorCheckDB.never[first.id] and not names():find(first.name,1,true))
w.CloseButton.scripts.OnClick() assert(not w.shown) ev("BAG_UPDATE_DELAYED") assert(not w.shown) ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") assert(w.shown)
SlashCmdList.VENDORCHECK("off") ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") assert(not w.shown) SlashCmdList.VENDORCHECK("reset") assert(w.shown and not next(VendorCheckDB.never))
-- a stack that grows after the click is not sold
SlashCmdList.VENDORCHECK("") now=now+1 for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,12) ev("BAG_UPDATE_DELAYED") now=now+1 used={}
w.sellAll.scripts.OnClick() bag[2].stackCount=20 tick() assert(table.concat(used,",")=="l11",table.concat(used,","))
-- unknown quest needs: nothing offered, recovers when loaded
now=now+1 put(1,11) local get=C_QuestLog.GetQuestObjectives C_QuestLog.GetQuestObjectives=function() return nil end
ev("QUEST_LOG_UPDATE") assert(names()=="" and w.empty.value:find("still loading"),names())
ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") assert(not w.shown)
C_QuestLog.GetQuestObjectives=function() return {{type="item",text=" : 0/5"}} end ev("QUEST_LOG_UPDATE") assert(names()=="")
C_QuestLog.GetQuestObjectives=get ev("QUEST_LOG_UPDATE") assert(names():find("A1"),names())
-- fewer quests read than held: warn
C_QuestLog.GetNumQuestLogEntries=function() return 1,3 end ev("QUEST_LOG_UPDATE") assert(names()=="" and w.empty.value:find("Only 1 of 3") and not w.sellAll.shown,w.empty.value)
C_QuestLog.GetNumQuestLogEntries=function() return 1 end ev("QUEST_LOG_UPDATE")
-- gap colours at the edges
now=now+1 for k in pairs(bag) do bag[k]=nil end I[11][5]=100 I[12][5]=100.2 put(1,11) put(2,12) ev("BAG_UPDATE_DELAYED")
assert(w.rows[1].gap.value=="|cff40ff400%|r",w.rows[1].gap.value) assert(w.rows[2].gap.value=="|cffff4040+<1%|r",w.rows[2].gap.value)
-- options: list, remove, drag to ignore, two-click reset, enable box
assert(registered) local o=VendorCheckOptions assert(not o.shown)
VendorCheckDB.never={[11]="A1"} o.scripts.OnShow(o) assert(o.rows[1].shown and o.rows[1].name.value=="A1" and o.mode.value=="Only when there is something to list")
ev("BAG_UPDATE_DELAYED") assert(not names():find("A1"),names())
o.rows[1].remove.scripts.OnClick() assert(not next(VendorCheckDB.never) and not o.rows[1].shown and names():find("A1") and o.empty.value=="Nothing is ignored.")
cursor=12 o.reset=o.reset local drop for _,x in ipairs(all) do if x.scripts.OnReceiveDrag then drop=x end end drop.scripts.OnReceiveDrag()
assert(VendorCheckDB.never[12]=="A2" and cleared and not names():find("A2"),names())
o.reset.scripts.OnClick() assert(VendorCheckDB.never[12]) o.reset.scripts.OnClick() assert(not next(VendorCheckDB.never))
local function pick(box,v) box:GenerateMenu() for _,r in ipairs(box.radios) do if r.data==v then return r.pick(r.data) end end error(v) end
pick(o.mode,"off") assert(VendorCheckDB.hidden and VendorCheckDB.mode=="off" and not w.shown)
pick(o.mode,"auto") assert(not VendorCheckDB.hidden and w.shown)
SlashCmdList.VENDORCHECK("options") assert(openedCategory==7) openedCategory=nil combat=true SlashCmdList.VENDORCHECK("options") assert(not openedCategory)
-- ignoring an item mid-sale stops its remaining stacks
VendorCheckDB.never={} for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,11) ev("BAG_UPDATE_DELAYED") now=now+1 used={}
w.sellAll.scripts.OnClick() VendorCheckDB.never[11]="A1" tick() assert(#used==1,#used)
-- blue and soulbound items, flags, order, confirm, and no popup when empty
C_QuestLog.GetNumQuestLogEntries=function() return 1 end
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end VendorCheckDB.never={}
ev("MERCHANT_SHOW") assert(not w.shown,"empty bags: no popup")
I[20]={"Blue",3,100,4,120,0} I[21]={"MyGear",2,300,4,nil,nil} I[22]={"MyEpic",4,500,2,nil,nil} I[23]={"Green",2,100,2,90,0} I[24]={"Shirt",2,100,4,90,0}
de[20]=500 de[23]=50 de[21]=999

put(1,23) ev("BAG_UPDATE_DELAYED") assert(w.shown,"pops up when something qualifies")
put(2,20) put(3,21) bag[3].isBound=true put(4,22) bag[4].isBound=true ev("BAG_UPDATE_DELAYED")
assert(names()=="MyEpic,MyGear,Green,Blue",names())
local r=w.rows assert(r[3].shard.shown and r[3].shard.icon.grey==true and not r[3].bound.shown)
assert(r[4].shard.shown and r[4].shard.icon.grey==false)
assert(r[1].bound.shown and not r[1].shard.shown and r[1].auction.value=="-" and r[1].gap.value=="-")
for i=1,4 do r[i].shard.scripts.OnEnter(r[i].shard) r[i].bound.scripts.OnEnter(r[i].bound) end
IsPlayerSpell=function(s) return s==13262 end ev("BAG_UPDATE_DELAYED") assert(r[2].shard.shown and r[2].bound.shown and r[2].shard.icon.grey==false,"enchanter sees soulbound")
IsPlayerSpell=nil ev("BAG_UPDATE_DELAYED")
now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==0 and w.sellAll.value=="Click again to sell" and w.note.value:find("soulbound"))
w.sellAll.scripts.OnClick() tick() assert(#used==0,"double click guard") now=now+1
put(5,24) ev("BAG_UPDATE_DELAYED") assert(w.sellAll.value~="Click again to sell","list change disarms") assert(names():find("Shirt"))
for _,x in ipairs(r) do if x.shown and x.entry.name=="Shirt" then assert(not x.shard.shown) end end
now=now+1 w.sellAll.scripts.OnClick() now=now+1 w.sellAll.scripts.OnClick() tick() assert(#used==5,#used)
-- only green unbound: sells on one click
now=now+1 put(1,23) ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==1)
-- an item that became soulbound after the click is not sold
now=now+1 put(1,23) put(2,23) ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() bag[2].isBound=true tick() assert(#used==1)
-- a half-given confirmation does not survive leaving the vendor
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end ev("MERCHANT_SHOW") now=now+1 put(1,20) bag[1].isBound=true ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW")
now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==0)
ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") now=now+1 assert(w.sellAll.value~="Click again to sell") w.sellAll.scripts.OnClick() tick() assert(#used==0)
-- soulbound items of any quality are listed
I[25]={"Orange",5,100,4,nil,nil} put(2,25) bag[2].isBound=true ev("BAG_UPDATE_DELAYED") assert(names():find("Orange"),names())
-- off then on again, by checkbox and by the window button, at and away from a vendor
local o=VendorCheckOptions VendorCheckDB.never={} for k in pairs(bag) do bag[k]=nil end put(1,23) IsPlayerSpell=nil
local function box(v) o.scripts.OnShow(o) pick(o.mode,v and "auto" or "off") end
local never for _,x in ipairs(all) do if x.value=="Don't show again" then never=x end end assert(never)
ev("MERCHANT_CLOSED") box(false) ev("MERCHANT_SHOW") assert(not w.shown) ev("MERCHANT_CLOSED") box(true) ev("MERCHANT_SHOW") assert(w.shown,"box, away")
box(false) assert(not w.shown) box(true) assert(w.shown,"box, at vendor")
never.scripts.OnClick() assert(not w.shown and VendorCheckDB.hidden) ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") assert(not w.shown)
o.scripts.OnShow(o) assert(o.mode.value=="Off") box(true) assert(w.shown,"button then box")
never.scripts.OnClick() ev("MERCHANT_CLOSED") box(true) ev("MERCHANT_SHOW") assert(w.shown,"button, box away, revisit")
for k in pairs(bag) do bag[k]=nil end box(false) assert(o.status.value:find("^Off")) box(true) assert(o.status.value:find("Nothing in your bags qualifies"),o.status.value)
put(1,23) o.scripts.OnShow(o) assert(o.status.value:find("1 item"),o.status.value)
say("ROUTES OK")
-- defaults for a first run and for saved data from 1.4
local saved=VendorCheckDB VendorCheckDB={percent=40,never={}} ev("PLAYER_LOGIN") assert(VendorCheckDB.rows==5 and VendorCheckDB.minTotal==1000 and VendorCheckDB.near==80 and VendorCheckDB.mode=="auto")
VendorCheckDB={rows=99,minTotal=0} ev("PLAYER_LOGIN") assert(VendorCheckDB.rows==20 and VendorCheckDB.minTotal==0)
VendorCheckDB={rows=1} ev("PLAYER_LOGIN") assert(VendorCheckDB.rows==3)
VendorCheckDB={confirm="valuable"} ev("PLAYER_LOGIN") local db=VendorCheckDB
local o=VendorCheckOptions
-- junk: vendor 2c, auction 4c is listed under a minimum, not with it off
C_QuestLog.GetNumQuestLogEntries=function() return 1 end
I[30]={"Junk",1,2,7,4,0} I[31]={"Pile",1,2,7,100,0} I[32]={"OldJunk",1,2,7,4,9} I[33]={"Pricey",1,1,7,999,0}
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end put(1,30) put(2,32) db.minTotal=1000
ev("MERCHANT_SHOW") assert(w.shown and names()=="Junk",names()) assert(w.rows[1].entry.cheap)
assert(w.rows[1].gap.value=="|cffff4040+100%|r",w.rows[1].gap.value)
assert(w.percent.value=="Up to 40% over vendor, or under 1000c total",w.percent.value)
local tip={} GameTooltip.AddLine=function(_,v) tip[#tip+1]=v end w.rows[1].scripts.OnEnter(w.rows[1])
assert(table.concat(tip," "):find("fetch only 4c at auction",1,true),table.concat(tip," "))
db.minTotal=0 ev("BAG_UPDATE_DELAYED") assert(names()=="",names()) assert(w.percent.value=="Auction up to 40% above vendor")
-- the total is every stack held, and "under" is strict
db.minTotal=1000 for k in pairs(bag) do bag[k]=nil end put(1,31,9) ev("BAG_UPDATE_DELAYED") assert(names()=="Pile",names())
put(2,31,1) ev("BAG_UPDATE_DELAYED") assert(names()=="",names())
bag[2]=nil put(1,31,5) put(2,31,4) ev("BAG_UPDATE_DELAYED") assert(names()=="Pile" and w.rows[1].count.value==9)
put(2,31,5) ev("BAG_UPDATE_DELAYED") assert(names()=="",names())
-- both price columns and the tooltip cover the whole lot
for k in pairs(bag) do bag[k]=nil end I[34]={"Leather",1,150,7,200,0} put(1,34,10) put(2,34,6) db.minTotal=1000 ev("BAG_UPDATE_DELAYED")
local r1=w.rows[1] assert(r1.entry.name=="Leather" and r1.count.value==16 and r1.auction.value=="3200c" and r1.vendor.value=="2400c" and not r1.entry.cheap,r1.auction.value)
tip={} r1.scripts.OnEnter(r1) assert(table.concat(tip," "):find("Each: 150c at the vendor, 200c at auction",1,true),table.concat(tip," "))
for k in pairs(bag) do bag[k]=nil end put(1,34,1) ev("BAG_UPDATE_DELAYED") tip={} r1.scripts.OnEnter(r1) assert(r1.auction.value=="200c" and not table.concat(tip," "):find("Each:",1,true))
put(2,9,3) I[9][3]=7 ev("BAG_UPDATE_DELAYED") for _,x in ipairs(w.rows) do if x.shown and x.entry.bound then assert(x.auction.value=="-" and x.vendor.value=="21c",x.vendor.value) tip={} x.scripts.OnEnter(x) assert(table.concat(tip," "):find("Each: 7c at the vendor",1,true) and not table.concat(tip," "):find("at auction",1,true)) end end I[9][3]=0
db.minTotal=1000
-- huge gaps stay short; close-priced items are not marked cheap
for k in pairs(bag) do bag[k]=nil end put(1,33) ev("BAG_UPDATE_DELAYED") assert(w.rows[1].gap.value=="|cffff4040>999%|r",w.rows[1].gap.value)
put(2,11) I[11][5]=101 ev("BAG_UPDATE_DELAYED") assert(w.rows[1].entry.name=="A1" and not w.rows[1].entry.cheap,names())
-- row count: grows, shrinks, clamps, resizes and reports the remainder
for k in pairs(bag) do bag[k]=nil end for i=1,12 do I[40+i]={"R"..(10+i),1,100,7,100+i,0} put(i,40+i) end
db.rows=5 db.minTotal=0 ev("BAG_UPDATE_DELAYED") local function count() local n=0 for _,r in ipairs(w.rows) do if r.shown then n=n+1 end end return n end
assert(count()==5 and w.height==226 and w.more.value=="7 more after these",w.height)
local minus,plus={},{} for _,x in ipairs(all) do if x.value=="-" and x.scripts.OnClick then minus[#minus+1]=x end if x.value=="+" and x.scripts.OnClick then plus[#plus+1]=x end end
local function optionButtons(label) local before=db[label] for i=1,#plus do local r,m,p,n=db.rows,db.minTotal,db.percent,db.near plus[i].scripts.OnClick() local hit=db[label]~=before db.rows,db.minTotal,db.percent,db.near=r,m,p,n if hit then return minus[i],plus[i] end end end
db.minTotal=1000 local lessRows,moreRows=optionButtons("rows") local lessMin,moreMin=optionButtons("minTotal") db.minTotal=0 ev("BAG_UPDATE_DELAYED")
o.scripts.OnShow(o) assert(o.rowCount.value=="Rows shown: 5",o.rowCount.value)
for _=1,3 do moreRows.scripts.OnClick() end assert(db.rows==8 and count()==8 and #w.offered==8 and w.height==295 and w.more.value=="4 more after these" and o.rowCount.value=="Rows shown: 8")
for _=1,30 do moreRows.scripts.OnClick() end assert(db.rows==20 and count()==12 and w.more.value=="")
for _=1,30 do lessRows.scripts.OnClick() end assert(db.rows==3 and count()==3 and #w.offered==3 and w.height==180 and w.sellAll.value=="Sell these 3",w.sellAll.value)
now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==3,"only the rows shown are sold: "..#used)
-- minimum steps through the choices and stops at both ends
db.minTotal=1000 moreMin.scripts.OnClick() assert(db.minTotal==1500) lessMin.scripts.OnClick() lessMin.scripts.OnClick() assert(db.minTotal==500)
for _=1,20 do lessMin.scripts.OnClick() end assert(db.minTotal==0 and o.minimum.value=="Minimum auction value: off")
moreMin.scripts.OnClick() assert(db.minTotal==50 and o.minimum.value=="Minimum auction value: 50c")
for _=1,20 do moreMin.scripts.OnClick() end assert(db.minTotal==50000)
db.minTotal=1234 lessMin.scripts.OnClick() assert(db.minTotal==1000) db.minTotal=99999 moreMin.scripts.OnClick() assert(db.minTotal==99999)
-- raising the minimum at a vendor opens a window that had nothing to show
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end put(1,30) db.minTotal=0 ev("MERCHANT_SHOW") assert(not w.shown)
moreMin.scripts.OnClick() assert(w.shown and names()=="Junk",names())
-- Disenchant Buddy: the icon needs an average close to the vendor price or above it
ev("MERCHANT_CLOSED") VendorCheckDB.never={} VendorCheckDB.minTotal=0 VendorCheckDB.rows=5 VendorCheckDB.percent=40
for k in pairs(bag) do bag[k]=nil end
I[30]={"Blade",2,100,2,100,0} put(1,30) de[30]=500
local mats={} Auctionator.API.v1.GetAuctionPriceByItemID=function(_,i) return mats[i] end
local result={{itemId=1,probability=80,minQuantity=1,maxQuantity=2},{itemId=2,probability=20,minQuantity=1,maxQuantity=1}}
local asked DisenchantBuddy={API={v1={GetDisenchantResults=function(who,l) assert(who=="VendorCheck") asked=l return result end}}}
ev("MERCHANT_SHOW") now=now+1
local function show(a,b) mats[1],mats[2]=a,b ev("BAG_UPDATE_DELAYED") local r=w.rows[1] assert(r.shown and r.entry.name=="Blade") 
  local lines={} GameTooltip.SetText=function(_,t) lines[#lines+1]=t end GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end
  if r.shard.shown then r.shard.scripts.OnEnter(r.shard) end return r,table.concat(lines," / ") end
local r,t=show(50,95) assert(asked=="l30" and not r.shard.shown,"79c of 100c is not close") -- 60+19
r,t=show(50,100) assert(r.shard.shown and r.shard.icon.grey==true and t:find("Average value each: 80c",1,true) and t:find("Close to",1,true),t)
r,t=show(50,200) assert(r.shard.shown and r.shard.icon.grey==true and r.entry.shards==100 and t:find("Close to",1,true) and not t:find("More than",1,true),t) -- equal is not more
r,t=show(3,nil) assert(t:find("At least, each: 4c",1,true),t) -- rounds to nearest
r,t=show(50,205) assert(r.shard.shown and r.shard.icon.grey==false and t:find("More than",1,true) and t:find("Disenchant Buddy results",1,true),t)
r,t=show(10,nil) assert(r.shard.shown and r.shard.icon.grey==true and t:find("At least, each: 12c",1,true) and t:find("may be worth more",1,true) and not t:find("Close to",1,true),t)
r,t=show(100,nil) assert(r.shard.icon.grey==false and t:find("At least, each: 120c",1,true) and t:find("More than",1,true),t)
r,t=show(nil,nil) assert(r.shard.shown and t:find("No estimate",1,true) and t:find("may be worth more",1,true),t)
-- unknown to it, broken, or absent: the icon shows as before, on Auctionator's estimate
local function fallback(why) local r,t=show(1,1) assert(r.shard.shown and r.shard.icon.grey==false and t:find("Estimated value each: 500c",1,true) and t:find("Auctionator material",1,true),why..": "..t) end
result=nil fallback("no result") result={} fallback("empty")
DisenchantBuddy.API.v1.GetDisenchantResults=function() error("changed") end fallback("error")
DisenchantBuddy={} fallback("no api") DisenchantBuddy={API=true} fallback("odd api") DisenchantBuddy=true fallback("odd global") DisenchantBuddy=nil fallback("absent")
de[30]=50 r,t=show(1,1) assert(r.shard.icon.grey==true and t:find("No more than",1,true),t)
de[30]=nil r,t=show(1,1) assert(r.shard.shown and t:find("No estimate",1,true),t)
-- 1.8 ---------------------------------------------------------------------------
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end DisenchantBuddy=nil
local keep=VendorCheckDB
VendorCheckDB={hidden=true} ev("PLAYER_LOGIN") assert(VendorCheckDB.mode=="off" and VendorCheckDB.hidden==true and VendorCheckDB.near==80 and VendorCheckDB.confirm=="always" and VendorCheckDB.sortKey==nil)
VendorCheckDB={} ev("PLAYER_LOGIN") assert(VendorCheckDB.mode=="auto" and VendorCheckDB.hidden==false)
VendorCheckDB={mode="bogus",near=999,confirm="x",sortKey="zzz",sortDesc=true} ev("PLAYER_LOGIN") assert(VendorCheckDB.mode=="auto" and VendorCheckDB.near==150 and VendorCheckDB.confirm=="always" and VendorCheckDB.sortKey==nil and VendorCheckDB.sortDesc==false)
VendorCheckDB={near=1,mode="always",confirm="always",sortKey="gap",sortDesc=true} ev("PLAYER_LOGIN") assert(VendorCheckDB.near==50 and VendorCheckDB.mode=="always" and VendorCheckDB.confirm=="always" and VendorCheckDB.sortKey=="gap" and VendorCheckDB.sortDesc==true and VendorCheckDB.hidden==false)
VendorCheckDB={rows="junk",near=true,percent="x",minTotal="y",never=5,mode=7,confirm=3,sortKey=4,sortDesc="q"} assert(pcall(function() ev("PLAYER_LOGIN") end),"junk saved values must not break login")
assert(VendorCheckDB.rows==5 and VendorCheckDB.near==80 and VendorCheckDB.percent==40 and VendorCheckDB.minTotal==1000 and type(VendorCheckDB.never)=="table" and VendorCheckDB.mode=="auto" and VendorCheckDB.confirm=="always" and VendorCheckDB.sortKey==nil and VendorCheckDB.sortDesc==false)
VendorCheckDB={confirm="valuable"} ev("PLAYER_LOGIN") assert(VendorCheckDB.confirm=="valuable","a chosen setting is kept")
VendorCheckDB={rows=7.5,near=95,percent=25,minTotal=300} ev("PLAYER_LOGIN") assert(VendorCheckDB.near==95 and VendorCheckDB.percent==25 and VendorCheckDB.minTotal==300 and VendorCheckDB.rows==7)
VendorCheckDB={hidden="yes"} ev("PLAYER_LOGIN") assert(VendorCheckDB.mode=="auto" and VendorCheckDB.hidden==false)
VendorCheckDB=keep ev("PLAYER_LOGIN") VendorCheckDB.minTotal=0 VendorCheckDB.rows=5 VendorCheckDB.never={}
local o2=VendorCheckOptions
-- open at vendors: only when there is something, always, or off
pick(o2.mode,"auto") ev("MERCHANT_SHOW") assert(not w.shown) ev("MERCHANT_CLOSED")
pick(o2.mode,"always") assert(VendorCheckDB.mode=="always" and not VendorCheckDB.hidden and pick(o2.mode,"always")=="close")
ev("MERCHANT_SHOW") assert(w.shown and w.empty.value=="Nothing worth vendoring right now." and not w.sellAll.shown)
assert(o2.status.value:find("^Always opens") and o2.mode.value=="Always",o2.status.value)
w.CloseButton.scripts.OnClick() assert(not w.shown) ev("BAG_UPDATE_DELAYED") assert(not w.shown) ev("MERCHANT_CLOSED") ev("MERCHANT_SHOW") assert(w.shown)
ev("MERCHANT_CLOSED") pick(o2.mode,"off") ev("MERCHANT_SHOW") assert(not w.shown and o2.status.value:find("^Off") and VendorCheckDB.hidden)
SlashCmdList.VENDORCHECK("") assert(VendorCheckDB.mode=="auto" and w.shown)
pick(o2.mode,"always") SlashCmdList.VENDORCHECK("") assert(VendorCheckDB.mode=="always")
SlashCmdList.VENDORCHECK("off") assert(VendorCheckDB.mode=="off" and not w.shown and VendorCheckDB.hidden)
ev("MERCHANT_CLOSED") pick(o2.mode,"auto")
-- confirmation: one click for plain items unless Always is chosen
I[50]={"Plain",1,100,7,100,0} I[51]={"Plain2",1,100,7,100,0} put(1,50) put(2,51)
ev("MERCHANT_SHOW") now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==2,"plain items sell on one click")
put(1,50) put(2,51) ev("BAG_UPDATE_DELAYED") now=now+1 pick(o2.confirm,"always") assert(VendorCheckDB.confirm=="always" and o2.confirm.value=="Always")
used={} w.sellAll.scripts.OnClick() tick() assert(#used==0 and w.sellAll.value=="Click again to sell" and w.note.value:find("Click Sell again to confirm",1,true),w.note.value)
now=now+1 w.sellAll.scripts.OnClick() tick() assert(#used==2)
pick(o2.confirm,"valuable") assert(VendorCheckDB.confirm=="valuable") ev("MERCHANT_CLOSED")
-- sorting by a column: biggest first, then smallest first, then the usual order
VendorCheckDB.rows=5 for k in pairs(bag) do bag[k]=nil end
I[60]={"S1",1,100,7,110,0} I[61]={"S2",1,200,7,250,0} I[62]={"S3",1,50,7,60,0} I[9][3]=7 put(1,60,2) put(2,61,1) put(3,62,9) put(4,9,1)
ev("MERCHANT_SHOW") assert(names()=="Bound,S1,S3,S2",names())
local function click(key) w.heads[key].scripts.OnClick() return names() end
local function arrows(key,desc) for k,h in pairs(w.heads) do assert(h.arrow.shown==(k==key),k) end if key then local c=w.heads[key].arrow.coords assert(c[3]==(desc and 0 or 1) and c[4]==(desc and 1 or 0),key) end end
assert(click("count")=="Bound,S3,S1,S2" and VendorCheckDB.sortKey=="count" and VendorCheckDB.sortDesc==true) arrows("count",true)
assert(click("count")=="Bound,S2,S1,S3" and VendorCheckDB.sortDesc==false) arrows("count",false)
assert(click("count")=="Bound,S1,S3,S2" and VendorCheckDB.sortKey==nil) arrows(nil)
assert(click("auction")=="Bound,S3,S2,S1") assert(click("auction")=="Bound,S1,S2,S3") assert(click("auction")=="Bound,S1,S3,S2")
assert(click("sell")=="Bound,S3,S1,S2") assert(click("sell")=="Bound,S1,S2,S3",names()) click("sell")
assert(click("gap")=="Bound,S2,S3,S1") assert(click("gap")=="Bound,S1,S3,S2") click("gap")
assert(click("auction")=="Bound,S3,S2,S1" and click("gap")=="Bound,S2,S3,S1" and VendorCheckDB.sortDesc==true,"another column starts biggest first") arrows("gap",true)
-- a sort clicked while a sale is running does nothing, so no row other than the clicked ones is sold
for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,12) put(3,13) put(4,14) ev("BAG_UPDATE_DELAYED") now=now+1 used={}
local was,dir=VendorCheckDB.sortKey,VendorCheckDB.sortDesc w.sellAll.scripts.OnClick() assert(#used==1) w.heads.count.scripts.OnClick() assert(VendorCheckDB.sortKey==was and VendorCheckDB.sortDesc==dir,"no sort mid-sale") tick() assert(#used==4,#used)
now=now+1 ev("BAG_UPDATE_DELAYED") for k in pairs(bag) do bag[k]=nil end put(1,60,2) put(2,61,1) put(3,62,9) put(4,9,1) ev("BAG_UPDATE_DELAYED") now=now+1
-- sorted before the rows are cut, and a reorder is never clickable at once
click("gap") click("gap") VendorCheckDB.rows=3 click("count") click("count") ev("BAG_UPDATE_DELAYED")
assert(names()=="Bound,S2,S1" and w.more.value=="1 more after these",names())
used={} w.rows[1].sell.scripts.OnClick() tick() assert(#used==0,"just reordered") now=now+1 click("count") assert(#used==0)
w.rows[1].sell.scripts.OnClick() assert(#used==0,"settling after a sort") now=now+1 VendorCheckDB.rows=5 ev("BAG_UPDATE_DELAYED")
-- the choice is kept
assert(VendorCheckDB.sortKey==nil) click("sell") VendorCheckDB.minTotal=0 ev("PLAYER_LOGIN") o2=VendorCheckOptions assert(VendorCheckDB.sortKey=="sell" and VendorCheckDB.sortDesc==true) click("sell") click("sell")
-- how old the prices are
local function scanText() ev("BAG_UPDATE_DELAYED") return w.scan.value end
Auctionator.SavedState=nil assert(scanText()=="|cffff4040No auction scan yet|r",scanText())
Auctionator.SavedState={TimeOfLastBrowseScan=0} assert(scanText():find("No auction scan yet"))
Auctionator.SavedState={TimeOfLastBrowseScan="x"} assert(scanText():find("No auction scan yet"))
Auctionator.SavedState={TimeOfLastBrowseScan=1000000-600} assert(scanText()=="Prices under 1 h old",scanText())
Auctionator.SavedState={TimeOfLastBrowseScan=1000000+500} assert(scanText()=="Prices under 1 h old")
Auctionator.SavedState={TimeOfLastBrowseScan=1000000-(3*3600+100)} assert(scanText()=="Prices 3 h old",scanText())
Auctionator.SavedState={TimeOfLastBrowseScan=1000000-71*3600} assert(scanText()=="Prices 71 h old",scanText())
Auctionator.SavedState={TimeOfLastBrowseScan=1000000-80*3600} assert(scanText()=="|cffff4040Prices 3 days old|r",scanText())
Auctionator.SavedState={TimeOfLastBrowseScan=1000000-72*3600} assert(scanText()=="|cffff4040Prices 3 days old|r","exactly three days is too old")
-- disenchant percentage in the settings: steps of 10 from 50 to 150 and applies at once
VendorCheckDB.near=80 for k in pairs(bag) do bag[k]=nil end I[70]={"Axe",2,100,2,100,0} put(1,70) mats[1]=90
DisenchantBuddy={API={v1={GetDisenchantResults=function() return {{itemId=1,probability=100,minQuantity=1,maxQuantity=1}} end}}}
ev("BAG_UPDATE_DELAYED") assert(w.rows[1].shard.shown,"90% of vendor passes 80%")
local function pairFor(field) for i=#all,2,-1 do local x=all[i] if x.value=="+" and x.scripts.OnClick then local snap={} for k,v in pairs(VendorCheckDB) do snap[k]=v end x.scripts.OnClick() local hit=VendorCheckDB[field]~=snap[field] for k,v in pairs(snap) do VendorCheckDB[k]=v end if hit then return all[i-1],x end end end end
local lessNear,moreNear=pairFor("near") assert(lessNear and lessNear.value=="-") VendorCheckDB.near=80
moreNear.scripts.OnClick() moreNear.scripts.OnClick() assert(VendorCheckDB.near==100 and o2.near.value=="Disenchant icon: from 100% of the vendor price",o2.near.value)
assert(not w.rows[1].shard.shown,"90% of vendor is under 100%")
for _=1,20 do moreNear.scripts.OnClick() end assert(VendorCheckDB.near==150)
for _=1,20 do lessNear.scripts.OnClick() end assert(VendorCheckDB.near==50 and w.rows[1].shard.shown and o2.near.value:find("from 50%%"))
o2.scripts.OnShow(o2) assert(o2.nearHint.value:find("Lit when",1,true),o2.nearHint.value)
DisenchantBuddy=nil o2.scripts.OnShow(o2) assert(o2.nearHint.value:find("isn't installed",1,true),o2.nearHint.value)
DisenchantBuddy={API=true} o2.scripts.OnShow(o2) assert(o2.nearHint.value:find("isn't installed",1,true))
DisenchantBuddy={API={v1={GetDisenchantResults="x"}}} o2.scripts.OnShow(o2) assert(o2.nearHint.value:find("isn't installed",1,true)) DisenchantBuddy=nil
-- confirming with nothing listed does nothing
pick(o2.confirm,"always") for k in pairs(bag) do bag[k]=nil end ev("BAG_UPDATE_DELAYED") now=now+1 w.sellAll.scripts.OnClick() assert(not w.note.value:find("Click Sell again",1,true) and #used==0) pick(o2.confirm,"valuable")
-- 1.9 ---------------------------------------------------------------------------
-- green rows stay above red ones, and soulbound above both, whatever the column sort
VendorCheckDB.rows=5 VendorCheckDB.minTotal=0 VendorCheckDB.percent=40 VendorCheckDB.sortKey=nil VendorCheckDB.never={}
I[80]={"Red",1,100,7,130,0} I[81]={"Even",1,100,7,100,0} I[82]={"Cheapgreen",1,10,7,9,0} I[9][3]=7
for k in pairs(bag) do bag[k]=nil end put(1,80,20) put(2,81,2) put(3,82,1) put(4,9,1) ev("BAG_UPDATE_DELAYED") now=now+1
assert(names()=="Bound,Cheapgreen,Even,Red",names())
for _,key in ipairs({"count","auction","sell","gap"}) do VendorCheckDB.sortKey=nil
  for _=1,2 do w.heads[key].scripts.OnClick() local n=names() assert(n:find("^Bound,") and n:find(",Red$"),key..": "..n) end end
VendorCheckDB.sortKey=nil ev("BAG_UPDATE_DELAYED")
assert(w.percent.value=="Auction up to 40% above vendor",w.percent.value)
-- quest items: shown with a marker, never sold, not counted against the row limit
local quests={{type="item",text="Linen: 3/10",numFulfilled=3,numRequired=10}}
C_QuestLog.GetNumQuestLogEntries=function() return 1 end
C_QuestLog.GetInfo=function() return {questID=77,title="Cloth Run"} end
C_QuestLog.GetQuestObjectives=function() return quests end
I[90]={"Linen",1,100,7,100,0} I[91]={"Dear",1,100,7,900,0}
for k in pairs(bag) do bag[k]=nil end for i=1,5 do put(i,40+i) end put(6,90,12) VendorCheckDB.rows=3 VendorCheckDB.confirm="valuable"
for i=1,5 do I[40+i][5]=100+i end ev("BAG_UPDATE_DELAYED") now=now+1
local function shownRows() local n=0 for _,r in ipairs(w.rows) do if r.shown then n=n+1 end end return n end
assert(shownRows()==4 and w.height==203 and #w.offered==3 and w.sellAll.value=="Sell these 3" and w.more.value=="2 more after these",w.height)
local q=w.rows[4] assert(q.entry.name=="Linen" and q.quest.shown and not q.sell.shown and not q.never.shown and q.progress.value=="3/10",q.entry.name)
assert(w.rows[1].sell.shown and w.rows[1].never.shown and not w.rows[1].quest.shown and w.rows[1].progress.value=="")
used={} q.sell.scripts.OnClick() tick() assert(#used==0,"a quest row can't be sold")
w.sellAll.scripts.OnClick() tick() assert(#used==3) for _,l in ipairs(used) do assert(l~="l90") end
-- fewer sale rows than the limit: quest rows sit in the space, window keeps its size
now=now+1 for k in pairs(bag) do bag[k]=nil end put(1,41) put(2,90,12) ev("BAG_UPDATE_DELAYED")
assert(shownRows()==2 and w.height==180 and w.rows[2].quest.shown and w.empty.value=="")
-- a reused row gets its buttons back once the quest is gone
quests={} ev("QUEST_LOG_UPDATE") assert(w.rows[2].sell.shown and w.rows[2].never.shown and not w.rows[2].quest.shown and w.rows[2].progress.value=="" and #w.offered==2)
quests={{type="item",text="Linen: 3/10",numFulfilled=3,numRequired=10}}
-- only quest items: no popup on its own, and no "nothing" text over the row when open
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end put(1,90,12) ev("MERCHANT_SHOW") assert(not w.shown)
pick(o2.mode,"always") assert(w.shown and shownRows()==1 and w.empty.value=="" and not w.sellAll.shown)
-- an item that wouldn't be listed anyway, or is ignored, gets no quest row
quests={{type="item",text="Dear: 0/2"}} for k in pairs(bag) do bag[k]=nil end put(1,91) ev("BAG_UPDATE_DELAYED") assert(shownRows()==0 and w.empty.value~="")
quests={{type="item",text="Linen: 0/2"}} for k in pairs(bag) do bag[k]=nil end put(1,90) VendorCheckDB.never={[90]="Linen"} ev("BAG_UPDATE_DELAYED") assert(shownRows()==0)
VendorCheckDB.never={} ev("BAG_UPDATE_DELAYED") assert(shownRows()==1 and w.rows[1].progress.value=="","no counts, no text")
-- hover: Questie's tooltip when it can give one, our own lines when it can't
local lines={} GameTooltip.SetText=function(_,t) lines={t} end GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end GameTooltip.NumLines=function() return #lines end
local function hover() w.rows[1].quest.scripts.OnEnter(w.rows[1].quest) return table.concat(lines," / ") end
quests={{type="item",text="Linen: 3/10",numFulfilled=3,numRequired=10}} ev("QUEST_LOG_UPDATE")
local function ours(why) local t=hover() assert(t:find("Needed for a quest",1,true) and t:find("Cloth Run",1,true) and t:find("Linen: 3/10",1,true),why..": "..t) end
Questie,QuestieLoader=nil,nil ours("no Questie")
local askedLink
QuestieLoader={ImportModule=function(_,n) assert(n=="QuestieLink") return {CreateQuestTooltip=function(_,l,tt) askedLink=l tt:AddLine("QUESTIE SAYS") end} end}
Questie={started=true} local t=hover() assert(askedLink=="questie:77:0" and t:find("QUESTIE SAYS",1,true) and not t:find("Cloth Run",1,true),t)
Questie={started=false} askedLink=nil ours("not started") assert(not askedLink)
Questie={started=true}
QuestieLoader={ImportModule=function() return {CreateQuestTooltip=function() end} end} ours("unknown quest")
QuestieLoader={ImportModule=function() return {} end} ours("changed API")
QuestieLoader=nil Questie=nil
local rowTip={} GameTooltip.AddLine=function(_,v) rowTip[#rowTip+1]=v end w.rows[1].scripts.OnEnter(w.rows[1]) assert(table.concat(rowTip," "):find("isn't sold from here",1,true))
-- two quests wanting the same item are both named
C_QuestLog.GetNumQuestLogEntries=function() return 2 end C_QuestLog.GetInfo=function(i) return {questID=i,title="Quest"..i} end
GameTooltip.AddLine=function(_,v) lines[#lines+1]=v end ev("QUEST_LOG_UPDATE") local t=hover() assert(t:find("Quest1",1,true) and t:find("Quest2",1,true),t)
-- 1.10 --------------------------------------------------------------------------
ev("MERCHANT_CLOSED") C_QuestLog.GetNumQuestLogEntries=function() return 1 end quests={}
C_QuestLog.GetInfo=function() return {questID=77,title="Cloth Run"} end C_QuestLog.GetQuestObjectives=function() return quests end
VendorCheckDB={minTotal=0,confirm="valuable"} ev("PLAYER_LOGIN") assert(next(VendorCheckDB.skip)==nil,"nothing is ticked for a new user")
-- never list: nothing ticked for a new user, so tools and everything else are listed
local page=VendorCheckNever assert(subPage==page and not page.shown and next(VendorCheckDB.skip)==nil)
page.scripts.OnShow(page)
local function line(key) for _,r in ipairs(page.lines) do if r.spec.key==key then return r end end error(key) end
local function tickbox(key,v) page.scripts.OnShow(page) local c=line(key).check c:SetChecked(v) c.scripts.OnClick(c) end
local function skipAll() for k in pairs(VendorCheckDB.skip) do VendorCheckDB.skip[k]=nil end ev("BAG_UPDATE_DELAYED") end
I[2901]={"Mining Pick",1,100,2,100,0} SUB[2901]=14 I[100]={"Odd Pole",1,100,2,100,0} SUB[100]=20 I[101]={"Dagger",1,100,2,100,0} SUB[101]=15
I[102]={"Potion",1,100,0,100,0} SUB[102]=1 I[103]={"Food",1,100,0,100,0} SUB[103]=5 I[104]={"Feather",1,100,15,100,0} SUB[104]=1
I[105]={"Junk15",1,100,15,100,0} SUB[105]=0 I[106]={"Arrow",1,100,6,100,0} SUB[106]=2 I[107]={"Quiver",1,100,11,100,0} SUB[107]=2
I[108]={"Cloth",1,100,7,100,0} SUB[108]=5
for k in pairs(bag) do bag[k]=nil end for s,i in ipairs({2901,100,101,102,103,104,105,106,107,108}) do put(s,i) end
VendorCheckDB.rows=20 ev("MERCHANT_SHOW") now=now+1
local function has(n) return (","..names()..","):find(","..n..",",1,true)~=nil end
local all={"Mining Pick","Odd Pole","Dagger","Potion","Food","Feather","Junk15","Arrow","Quiver","Cloth"}
for _,n in ipairs(all) do assert(has(n),n.." "..names()) end
local function only(key,...) skipAll() tickbox(key,true) assert(VendorCheckDB.skip[key]==true) local gone={} for _,n in ipairs({...}) do gone[n]=true end
  for _,n in ipairs(all) do assert((not has(n))==(gone[n]==true),key..": "..n.." / "..names()) end tickbox(key,false) assert(VendorCheckDB.skip[key]==nil) for _,n in ipairs(all) do assert(has(n),key.." untick "..n) end end
only("tools","Mining Pick","Odd Pole") only("reagents","Feather") only("use","Potion","Food") only("use.potion","Potion") only("use.food","Food")
only("weapon","Mining Pick","Odd Pole","Dagger") only("weapon.dagger","Dagger") only("weapon.other","Mining Pick")
only("ammo","Arrow","Quiver") only("ammo.arrow","Arrow") only("ammo.quiver","Quiver") only("craft","Cloth") only("craft.cloth","Cloth")
-- a soulbound item of a ticked kind is left out too
skipAll() bag[4].isBound=true ev("BAG_UPDATE_DELAYED") assert(has("Potion")) tickbox("use",true) assert(not has("Potion")) bag[4].isBound=false
-- every tickable key is unique and every match names a class
local seen={} for _,r in ipairs(page.lines) do assert(not seen[r.spec.key],r.spec.key) seen[r.spec.key]=true for _,m in ipairs(r.spec.match) do assert(type(m[1])=="number") end end
-- the page: subcategories hidden until opened; a ticked parent covers and locks them
skipAll() page.scripts.OnShow(page)
local potion,use=line("use.potion"),line("use") assert(not potion.shown and use.shown and use.expand.normal:find("Plus"))
use.expand.scripts.OnClick() assert(potion.shown and use.expand.normal:find("Minus") and potion.check.enabled==true and not potion.check.checked)
tickbox("use",true) assert(potion.check.checked==true and potion.check.enabled==false and VendorCheckDB.skip["use.potion"]==nil)
tickbox("use",false) assert(potion.check.checked==false and potion.check.enabled==true)
tickbox("use.potion",true) tickbox("use.food",true) use.expand.scripts.OnClick() assert(not potion.shown and use.label.value=="Consumables (2 ticked inside)",use.label.value)
-- junk saved ticks are dropped; real ones are kept
VendorCheckDB={minTotal=0,confirm="valuable",skip={tools=true,bogus=true,reagents="yes",["use.potion"]=true},listTools=false} ev("PLAYER_LOGIN")
assert(VendorCheckDB.skip.tools==true and VendorCheckDB.skip["use.potion"]==true and VendorCheckDB.skip.bogus==nil and VendorCheckDB.skip.reagents==nil and VendorCheckDB.listTools==nil)
VendorCheckDB={minTotal=0,confirm="valuable",skip="junk"} assert(pcall(function() ev("PLAYER_LOGIN") end) and next(VendorCheckDB.skip)==nil)
-- ticking a kind mid-sale stops what is still waiting
VendorCheckDB={minTotal=0,confirm="valuable"} ev("PLAYER_LOGIN") for k in pairs(bag) do bag[k]=nil end put(1,102) put(2,102) put(3,11)
ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() assert(used[1]=="l102",used[1]) VendorCheckDB.skip["use.potion"]=true tick() assert(table.concat(used,",")=="l102,l11",table.concat(used,","))
-- a quest taken mid-sale protects its item; the rest still sell
VendorCheckDB={minTotal=0,confirm="valuable"} ev("PLAYER_LOGIN") for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,12) put(3,13) I[11][5]=101 I[12][5]=102 I[13][5]=103
ev("BAG_UPDATE_DELAYED") now=now+1 assert(names()=="A1,A2,A3",names()) used={}
w.sellAll.scripts.OnClick() assert(#used==1) quests={{type="item",text="A2: 0/1"}} tick() assert(table.concat(used,",")=="l11,l13",table.concat(used,","))
-- a quest log that stops being readable mid-sale ends the sale
quests={} for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,12) put(3,13) ev("BAG_UPDATE_DELAYED") now=now+1 used={}
w.sellAll.scripts.OnClick() C_QuestLog.GetNumQuestLogEntries=function() return 1,2 end tick() assert(#used==1,#used)
now=now+1 w.sellAll.scripts.OnClick() tick() assert(#used==1) C_QuestLog.GetNumQuestLogEntries=function() return 1 end
-- once stopped it does not pick up again when the log comes back
ev("BAG_UPDATE_DELAYED") for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,12) put(3,13) ev("BAG_UPDATE_DELAYED") now=now+1 used={}
w.sellAll.scripts.OnClick() C_QuestLog.GetNumQuestLogEntries=function() return 1,2 end tickers[#tickers].f() C_QuestLog.GetNumQuestLogEntries=function() return 1 end tick() assert(#used==1,"resumed: "..#used)
for k in pairs(bag) do bag[k]=nil end put(1,12) put(2,13)
-- and a fresh sale works again afterwards
ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() tick() assert(#used==2,#used)
-- a half-read log opens the window to say why, even in "only when something" mode
ev("MERCHANT_CLOSED") for k in pairs(bag) do bag[k]=nil end put(1,11) C_QuestLog.GetNumQuestLogEntries=function() return 1,2 end
ev("MERCHANT_SHOW") assert(w.shown and w.empty.value:find("Only 1 of 2",1,true) and names()=="") VendorCheckOptions.scripts.OnShow(VendorCheckOptions) assert(VendorCheckOptions.status.value:find("Only 1 of 2",1,true),VendorCheckOptions.status.value)
C_QuestLog.GetNumQuestLogEntries=function() return 1 end
-- a Chinese client's full-width colon still protects the item
quests={{type="item",text="A1\239\188\1540/1"}} ev("QUEST_LOG_UPDATE") assert(names()=="" and w.rows[1].entry.quests,names())
-- 1.12: ignored items under the Never list headings, two across; Never list in two columns
VendorCheckDB={minTotal=0,confirm="valuable"} ev("PLAYER_LOGIN") local o4=VendorCheckOptions
I[2901]={"Mining Pick",1,100,2,100,0} SUB[2901]=14 I[110]={"Zeal Potion",1,100,0,100,0} SUB[110]=1 I[111]={"Aqua Potion",1,100,0,100,0} SUB[111]=1
I[112]={"Mid Potion",1,100,0,100,0} SUB[112]=1 I[113]={"Bread",1,100,0,100,0} SUB[113]=5 I[114]={"Odd Use",1,100,0,100,0} SUB[114]=99
I[115]={"Hearth",1,100,15,100,0} SUB[115]=0
VendorCheckDB.never={[110]="Zeal Potion",[115]="Hearth",[111]="Aqua Potion",[999999]="Unknown Thing",[113]="Bread",[2901]="Mining Pick",[112]="Mid Potion",[114]="Odd Use"}
o4.scripts.OnShow(o4)
local function order() local out={} for _,r in ipairs(o4.rows) do if r.shown then out[#out+1]=r.name.value end end return table.concat(out,",") end
assert(order()=="Mining Pick,Odd Use,Aqua Potion,Mid Potion,Zeal Potion,Bread,Hearth,Unknown Thing",order())
local function heads() local out={} for _,h in ipairs(o4.headings) do if h.shown then out[#out+1]=h.value end end return table.concat(out,"|") end
assert(heads()=="Tools and fishing poles|Consumables|Consumables: Potions|Consumables: Food and drink|Other",heads())
local function at(i) local p=o4.rows[i].point return p[2]..","..p[3] end
-- heading 20, row 24: an odd item leaves its line, a pair shares one
assert(at(1)=="0,-20" and at(2)=="0,-64" and at(3)=="0,-108" and at(4)=="295,-108" and at(5)=="0,-132",at(1).." "..at(2).." "..at(3).." "..at(4).." "..at(5))
assert(at(6)=="0,-176" and at(7)=="0,-220" and at(8)=="295,-220" and o4.list.height==244,at(6).." "..at(7).." "..tostring(o4.list.height))
-- removing a row removes that item, not its neighbour, and unused headings are hidden
o4.rows[4].remove.scripts.OnClick() assert(VendorCheckDB.never[112]==nil and VendorCheckDB.never[111] and VendorCheckDB.never[110])
VendorCheckDB.never={[113]="Bread"} o4.scripts.OnShow(o4) assert(order()=="Bread" and heads()=="Consumables: Food and drink" and o4.list.height==44,heads())
VendorCheckDB.never={} o4.scripts.OnShow(o4) assert(order()=="" and heads()=="" and o4.empty.value=="Nothing is ignored." and not o4.reset.shown)
-- never page: two columns that grow independently
local pg=VendorCheckNever pg.scripts.OnShow(pg)
local function ln(key) for _,r in ipairs(pg.lines) do if r.spec.key==key then return r end end end
local function pos(key) local p=ln(key).point return p[2]..","..(p[3]==0 and 0 or p[3]) end
assert(pos("tools")=="0,0" and pos("weapon")=="0,-96" and pos("armour")=="300,0" and pos("bag")=="300,-72",pos("weapon").." "..pos("armour"))
for _,key in ipairs({"use","armour"}) do ln(key).expand.scripts.OnClick() end
assert(pos("craft")=="0,-"..(3+10)*24 and pos("recipe")=="300,-"..(1+8)*24 and pos("use.potion")=="0,-72",pos("craft").." "..pos("recipe"))
for _,key in ipairs({"use","armour"}) do ln(key).expand.scripts.OnClick() end
-- 1.13: settings per character -------------------------------------------------
quests={} -- an earlier section left A1 wanted by a quest
local function account(t) VendorCheckDB=t ev("PLAYER_LOGIN") return ACCOUNT end
-- loose settings from before are copied to each character, and left alone
who="Alpha" local acc=account({percent=20,rows=10,mode="always",never={[11]="A1"},skip={tools=true},minTotal=500})
local alpha=acc.chars["Alpha-Realm"] assert(alpha==VendorCheckDB and alpha.percent==20 and alpha.rows==10 and alpha.mode=="always" and alpha.never[11]=="A1" and alpha.skip.tools and alpha.chars==nil)
assert(alpha.never~=acc.never and alpha.skip~=acc.skip,"copies, not the same tables")
alpha.never[12]="A2" alpha.percent=70 alpha.skip.use=true
who="Beta" account(acc) local beta=VendorCheckDB assert(beta~=alpha and beta.percent==20 and beta.never[11]=="A1" and not beta.never[12] and not beta.skip.use,"the second starts from the old settings, not the first character's")
assert(acc.percent==20 and not acc.never[12])
who="Alpha" account(acc) assert(VendorCheckDB==alpha and alpha.percent==70 and alpha.never[12]=="A2","kept on return")
-- a brand new user: defaults, nothing ticked, nothing to copy from
who="Solo" local fresh=account({}) assert(VendorCheckDB.percent==40 and VendorCheckDB.rows==5 and next(VendorCheckDB.skip)==nil and next(VendorCheckDB.never)==nil)
local o5=VendorCheckOptions o5.scripts.OnShow(o5) assert(not o5.sourceLabel.shown and not o5.source.shown and not o5.copy.shown and o5.title.value=="VendorCheck: Solo",o5.title.value)
-- copying: choose, then two clicks; a true copy, applied to the open window at once
beta.percent=10 beta.never={[13]="A3"} beta.skip={armour=true} acc.chars["Gamma-Other"]={percent=90}
who="Alpha" account(acc) local o6=VendorCheckOptions o6.scripts.OnShow(o6)
assert(o6.sourceLabel.shown and o6.source.shown and o6.source.default=="Choose a character..." and not o6.copy.shown and o6.source.value==nil)
local labels={} for _,r in ipairs(o6.source.radios) do labels[#labels+1]=r.label end assert(table.concat(labels,",")=="Beta,Gamma (Other)",table.concat(labels,","))
pick(o6.source,"Beta-Realm") assert(o6.copy.shown and o6.copy.value=="Copy")
o6.copy.scripts.OnClick() assert(o6.copy.value=="Click again to copy" and ACCOUNT.chars["Alpha-Realm"].percent==70,"one click changes nothing")
o6.scripts.OnShow(o6) assert(o6.copy.value=="Copy","leaving the page disarms")
o6.copy.scripts.OnClick() assert(ACCOUNT.chars["Alpha-Realm"]==alpha,"one click after returning only arms") o6.copy.scripts.OnClick() local now_=acc.chars["Alpha-Realm"]
assert(now_~=alpha and now_~=beta and now_.percent==10 and now_.never[13]=="A3" and not now_.never[11] and now_.skip.armour and not now_.skip.tools,"copied")
assert(now_.never~=beta.never and now_.skip~=beta.skip) now_.never[14]="A4" assert(not beta.never[14])
assert(not o6.copy.shown and o6.rowCount.value=="Rows shown: "..now_.rows)
-- what the add-on now uses is the copy: ignoring from the window lands there
VendorCheckDB=now_ for k in pairs(bag) do bag[k]=nil end put(1,11) put(2,13) ev("MERCHANT_SHOW") now=now+1 assert(w.shown and names()=="A1",names())
w.rows[1].never.scripts.OnClick() assert(now_.never[11] and not beta.never[11])
-- copying a half-written character fills the gaps; copying mid-sale stops the sale
for k in pairs(bag) do bag[k]=nil end put(1,12) put(2,12) now_.confirm="valuable" ev("BAG_UPDATE_DELAYED") now=now+1 used={} w.sellAll.scripts.OnClick() assert(#used==1)
pick(o6.source,"Gamma-Other") o6.copy.scripts.OnClick() o6.copy.scripts.OnClick() tick() assert(#used==1,"copy stops the sale")
local g=acc.chars["Alpha-Realm"] assert(g.percent==90 and g.rows==5 and g.mode=="auto" and type(g.never)=="table")
-- the never page names the character, and junk saved tables don't break login
local pg2=VendorCheckNever pg2.scripts.OnShow(pg2)
who="Junk" assert(pcall(account,{chars="x",never=5})) who="Junk" assert(pcall(account,{chars={["Junk-Realm"]=7,[5]="y"}})) assert(type(VendorCheckDB.never)=="table")
VendorCheckOptions.scripts.OnShow(VendorCheckOptions)
-- 1.13.0 keyed by first name: settings follow to the full name, and namesakes each get a copy
local function login(t,first,last) who,surname=first,last VendorCheckDB=t events.scripts.OnEvent(events,"PLAYER_LOGIN") return VendorCheckDB end
local a=login({percent=5,chars={["Ann-Realm"]={percent=70,never={[11]="A1"}},["Bob-Realm"]={percent=30}}},"Ann","Stone")
local s=a.chars["Ann Stone-Realm"] assert(s and s.percent==70 and s.never[11]=="A1" and not a.chars["Ann-Realm"] and a.chars["Bob-Realm"].percent==30,"settings move")
s.percent=80 login(a,"Ann","Reed") local r=a.chars["Ann Reed-Realm"] assert(r.percent==70 and r.never[11]=="A1" and r~=s and r.never~=s.never and s.percent==80,"namesake gets its own copy")
login(a,"Ann","Stone") assert(a.chars["Ann Stone-Realm"].percent==80,"second login changes nothing")
login(a,"Cat","Moss") assert(a.chars["Cat Moss-Realm"].percent==5 and a.chars["Cat Moss-Realm"].retired==nil and a.chars["Cat Moss-Realm"].chars==nil,"new character starts from the loose settings")
VendorCheckOptions.scripts.OnShow(VendorCheckOptions)
say("PASS")
