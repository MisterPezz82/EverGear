-- Logs what a game sends to the handheld's video chip, with the beam position, in MAME.
local out=io.open(os.getenv('OUT'),'w'); local n,scr=0,nil; local tap,rtap
local latch,lo,va,code=false,0,0,0; local A,B=tonumber(os.getenv('FROM')),tonumber(os.getenv('TO'))
local run=nil
local t0=0
local bad=0
local function safe(f) return function(...) local r=table.pack(pcall(f,...)); if not r[1] then bad=bad+1; if bad<4 then print('TAP '..tostring(r[2])) end end end end
local function flush() if run then out:write(string.format('%d %s %d,%d-%d,%d addr %04x n %d first %s pc %04x\n',run.f,run.k,run.y,run.x,run.y2,run.x2,run.a,run.n,run.d,run.pc)); run=nil end end
local function ev(k,a,d) if n<A or n>B then return end
  local c=math.floor((manager.machine.time:as_double()-t0)*3579545+.5); local y,x=c//228,c%228
  if run and run.k==k and run.a+run.n==a then run.n=run.n+1; run.y2=y; run.x2=x; if run.n<=8 then run.d=run.d..string.format('%02x',d) end; return end
  flush(); run={f=n,k=k,a=a,n=1,y=y,x=x,y2=y,x2=x,d=string.format('%02x',d),pc=manager.machine.devices[':maincpu'].state['PC'].value} end
emu.register_frame_done(function() n=n+1; t0=manager.machine.time:as_double()
 if n==2 then for _,s in pairs(manager.machine.screens) do scr=s break end
  local io_=manager.machine.devices[':maincpu'].spaces['io']
  tap=io_:install_write_tap(0,0xff,'w',safe(function(a,d) a=a&0xff
    if a>=0x80 and a<0xc0 then
      if a&1==1 then if not latch then lo=d; latch=true; va=(va&0x3f00)|d else latch=false; va=((d&0x3f)<<8)|lo; code=d>>6
          if code==2 then flush(); ev('reg'..(d&15),0,lo); flush() end end
      else latch=false; if code==3 then ev('cram',va,d) else ev('vram',va,d) end; va=(va+1)&0x3fff end end end))
  rtap=io_:install_read_tap(0,0xff,'r',safe(function(a,d) a=a&0xff; if a>=0x80 and a<0xc0 then latch=false; flush(); if a&1==0 then ev('rdata',va,d); va=(va+1)&0x3fff else ev('status',0,d) end; flush() elseif a>=0x40 and a<0x80 and (os.getenv('VC')) then flush() ev('vcount',a,d) flush() end end))
 end
 if n==60 then print('io taps',tap,rtap,va,code) end
 if n>B+1 then flush(); out:close(); manager.machine:exit() end end)
