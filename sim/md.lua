-- Compiled launcher on MAME's Mega Drive, with the FPGA replaced by recorded frames that
-- arrive at the handheld's own rate (59.92 a second), whatever the launcher is doing.
local f=assert(io.open(os.getenv('FRAMES'),'rb')); local all=f:read('*a'); f:close()
local W=7416; local total=#all//(2*W); assert(total>=4)
local env=function(n) return tonumber(os.getenv(n) or '0') end
local press,menu,bad,phase,hold=env('PRESS')==1,env('MENU')==1,env('BAD'),env('PHASE'),env('HOLD')==1
-- The handheld is held in step, so pictures come once a console refresh. Each is ready 2.3 lines before the
-- launcher's sync write, give or take PHASE hundredths of a line.
local PERIOD,LEAD=262*3420/53693175,118/262
local synced,far=nil,0
local run,mode,pad,seen,n,taps,reads=false,0,0,0,0,{},0
local born,shown,pend,ready,made,dropped,releases,opens,start,cur=nil,0,false,false,0,0,0,0,nil,0
local onmin,onmax,offmin,offmax=999,0,999,0
local edge,onpos,off,back={999,0},{999,0},false,{}
local function span(t,y) t[1]=math.min(t[1],y);t[2]=math.max(t[2],y) end
local WANT=env('WANT')>0 and env('WANT') or 120
local function safe(f) return function(...)
  local r=table.pack(pcall(f,...)); if not r[1] then print('SCRIPT ERROR '..tostring(r[2])); return end
  return table.unpack(r,2) end end
local function space() return manager.machine.devices[':maincpu'].spaces['program'] end
local function now() return manager.machine.time:as_double() end
local quiet,lastline,mixes,skip=false,-1,0,0
local beam={on={999,-999},off={999,-999}}   -- when the display is really switched, in lines from the first time it came on
local function vline() quiet=true; local v=space():read_u16(0xc00008)>>8; quiet=false; return v end
local function step()                       -- frames finished since last time
  if not born then return end
  while now()>=born+made*PERIOD do
    made=made+1
    if ready then pend=true; pendt=born+(made-1)*PERIOD else ready=true; cur=made-1 end
  end
  -- A waiting page is lost once the next picture starts, 118 lines later.
  if pend and now()>pendt+PERIOD*LEAD then pend=false; dropped=dropped+1 end end
local function word(k,o) local p=(k%total)*2*W+2*o+1; local a,b=all:byte(p,p+1); return a*256+b end
local function snap(s) for _,scr in pairs(manager.machine.screens) do scr:snapshot(s) break end end
emu.register_frame_done(safe(function()
 n=n+1
 if n==1 then
  local s,th=space(),0
  taps[1]=s:install_write_tap(0xa10002,0xa10003,'th',safe(function(a,d) th=d&64 end))
  taps[2]=s:install_read_tap(0xa10002,0xa10003,'pad',safe(function(a,d)
    if menu and not run then
      if env('UP')==1 and n>=104 and n<108 then return th~=0 and 0xfffe or 0xfff2 end
      local l=(n-104)//8; if n>=104 and l<env('LEFTS') and (n-104)%8<4 then return th~=0 and 0xfffb or 0xfff3 end
      if n<100 then return th~=0 and 0xffdf or 0xfff3 end
      if env('PLAIN')==0 and n>=110 and n<114 then return th~=0 and 0xfff7 or 0xfff3 end
      local a=env('A'); if a>0 and n>=115 and n<118 or a>1 and n>=125 and n<127 then return th~=0 and 0xffff or 0xffe3 end
      if env('PLAIN')==0 and n>=120 and n<124 then return th~=0 and (env('TURBO')==1 and 0xffef or 0xffdf) or 0xfff3 end
      if n>=130 and n<134 then return th~=0 and 0xffff or 0xffd3 end
    end
    if env('TURBO')==1 and not menu and not run and n>=90 and n<96 then return th~=0 and 0xffef or 0xfff3 end   -- B tapped
    if hold then return th~=0 and 0xffff or 0xffe3 end                -- A held
    if run and press then return th~=0 and 0xffd7 or 0xffd3 end       -- C, right, Start
    return th~=0 and 0xffff or 0xfff3 end))
  taps[0]=s:install_read_tap(0xa10000,0xa10001,'version',safe(function(a,d) return env('JP')==1 and d&0xff7f or d|0x80 end))
  -- MIX: the first reading of every line is wrong, as if taken while the counter moved. 1 mixes the bits of both
  -- lines, 2 gives 255 and 3 gives 0.
  if env('MIX')>0 then taps[8]=s:install_read_tap(0xc00008,0xc00009,'line',safe(function(a,d)
    local y=d>>8; if quiet or y==lastline or y==lastline-1 then return d end -- MAME's counter can step back a line
    local was=lastline; lastline=y; if not run or was<0 then return d end
    skip=(skip+1)%(env('MIXN')>0 and env('MIXN') or 1); if skip>0 then return d end; mixes=mixes+1; local m=env('MIX'); return (m==1 and (was|y) or m==2 and 255 or 0)<<8|(d&255) end)) end
  taps[3]=s:install_read_tap(0x3e0000,0x3e001f,'regs',safe(function(a) step()
    local i=(a&31)//2
    if i==0 then return 0x4747 elseif i==1 then return 11 elseif i==4 then return mode
    elseif i==5 then return 1 elseif i==6 then return word(cur,0) elseif i==7 then return ready and 1 or 0 end return 0 end))
  taps[4]=s:install_write_tap(0x3e0000,0x3e001f,'cmd',safe(function(a,d) step()
    local i=(a&31)//2
    if i==4 then mode=d; print('MODE '..d) end
    if i==10 then
      if not run then synced=now()
      else                                  -- the same rule as gg_sync.sv
        local L=PERIOD/262; local past=(now()-born-(made-1)*PERIOD)/L-2.3; if past<0 then past=past+262 end
        born=born+(past>=200 and -0.087 or past>=4 and 1.96 or 0.169)*L
        if made0 then far=math.max(far,past>=200 and 262-past or past) end
      end
    end
    if i==2 then assert(d==1); assert(synced and now()-synced<0.001,'started out of step'); run=true; born=synced+PERIOD*(1+(phase/100-2.3)/262) end
    if i==3 and run then seen=seen|d end
    if i==9 then assert(ready,'release without a frame'); releases=releases+1
      if pend then pend=false; cur=made-1 else ready=false end end end))
  taps[5]=s:install_read_tap(0x300000,0x307fff,'pixels',safe(function(a)
    local w=(a&0x7fff)//2; assert(ready,'read without a frame'); reads=reads+1
    local v
    if w<6528 then v=word(cur,1+w); assert(v~=0xdead or w>=5760+(word(cur,0)&127)*16,'')
    elseif w>=0x1c00 and w<0x1e40 then local r,c=(w-0x1c00)//32,(w-0x1c00)%32; v=c<20 and word(cur,6529+r*20+c) or 0
    elseif w>=0x1f00 and w<0x1f20 then v=word(cur,6889+w-0x1f00)
    elseif w>=0x2000 and w<0x20c0 then v=word(cur,6921+w-0x2000)
    elseif w>=0x1f21 and w<0x1f30 then v=word(cur,7113+w-0x1f21); bands=true
    elseif w>=0x2400 and w<0x2520 then v=word(cur,7128+w-0x2400)
    else error('bad address '..w) end
    return reads<=bad and (bad<1e8 or (not born) or reads<30000) and reads%97==0 and v~1 or v end))
 end
 if n==5 then
  taps[6]=space():install_write_tap(0xc00004,0xc00005,'vdp',safe(function(a,d)
    if d>=0x8700 and d<0x8740 then back[#back+1]=string.format('%d:%x',run and vline() or -1,d&63) end
    if opens>0 or (run and releases>0 and d==0x8154) then
      if d==0x8154 then local y=vline(); if opens==0 then start=n; made0=made; rel0=releases; drop0=dropped end
        opens=opens+1; if opens>1 then onmin=math.min(onmin,y);onmax=math.max(onmax,y) end end
      if off and vline()>=205 then off=false; span(edge,vline()) end       -- the second set of copies
      if d==0x8114 then off=true end
      if d==0x8154 then          -- 68000 cycles since MAME's line counter moved, which it does about cycle 480 of 488
        span(onpos,math.floor((now()%(3420/53693175)*7670453+8)%488)) end
      if d==0x8154 or d==0x8114 then beam.t=beam.t or now(); span(d==0x8154 and beam.on or beam.off,((now()-beam.t)/PERIOD+0.5)%1*262-131) end
      if d==0x8114 then local y=vline(); offmin=math.min(offmin,y);offmax=math.max(offmax,y) end end end))
 end
 if n==(menu and 127 or env('TURBO')==1 and 110 or 80) then snap('start.png') end
 if env('ANIM')==1 and n%2==0 and n<320 then snap(string.format('a%03d.png',n)) end
 if start and n==start+WANT then snap('play.png')
  print('LINES '..onmin..' '..onmax..' '..offmin..' '..offmax)
  print('EDGE '..edge[1]..' '..edge[2]); print('ONPOS '..onpos[1]..' '..onpos[2]); print('BACK '..table.concat(back,' '))
  if env('MIX')>0 then print('MIXES '..mixes) end
  print(string.format('BEAM %.2f %.2f %.2f %.2f',beam.on[1],beam.on[2],beam.off[1],beam.off[2]))
  print('KEYS '..seen)
  print(string.format('STEP %.2f',far))
  print('SHOWN '..cur%total)
  print('DONE refreshes '..WANT..' new pictures '..(releases-rel0)..' made '..(made-made0)..' lost '..(dropped-drop0)); manager.machine:exit() end
end))
