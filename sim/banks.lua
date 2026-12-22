-- Every bank number a game asks for, with the frame it first appears.
local n,seen,t,go=0,{},nil,nil
emu.register_frame_done(function() n=n+1
 if n==1 then local m=manager.machine.devices[':maincpu'].spaces['program']
  t=m:install_write_tap(0xfffc,0xffff,'b',function(a,d) local k=string.format('%04x:%02x',a,d&255); if not seen[k] then seen[k]=n; end end) end
 if n==tonumber(os.getenv('TO')) then local r={} for k,f in pairs(seen) do r[#r+1]=k..'@'..f end table.sort(r); print('BANKS '..table.concat(r,' ')); manager.machine:exit() end end)
