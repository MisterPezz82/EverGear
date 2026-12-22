-- Runs a game in MAME's Game Gear with a button script and takes pictures, to plan the core run.
local script={}; for f,l,b in (os.getenv('KEYS')..' '):gmatch('(%d+)%+(%d+):(%w+) ') do script[#script+1]={tonumber(f),tonumber(l),b} end
local every,last=tonumber(os.getenv('EVERY')),tonumber(os.getenv('LAST')); local n=0; local map
local names={U='Up',D='Down',L='Left',R='Right',A='Button 1',B='Button 2',S='Start'}
emu.register_frame_done(function() n=n+1
 if n==2 then map={}; for t,p in pairs(manager.machine.ioport.ports) do for fn,f in pairs(p.fields) do for k,v in pairs(names) do
   if fn:find(v,1,true) then map[k]=map[k] or {}; table.insert(map[k],f); if os.getenv('SHOWP') then print(t,fn,k) end end end end end end
 if map then for k,fs in pairs(map) do local on=0; for _,s in ipairs(script) do if s[3]:find(k,1,true) and n>=s[1] and n<s[1]+s[2] then on=1 end end
   for _,f in ipairs(fs) do f:set_value(on) end end end
 if n%every==0 then for _,scr in pairs(manager.machine.screens) do scr:snapshot(string.format('%05d.png',n)) break end end
 if n>=last then manager.machine:exit() end end)
