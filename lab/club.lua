-- Escolhas de brancas. Sem consultar Stockfish. Tenta desenvolver, trocar
-- favoravelmente, evitar peças soltas e procurar mates em um lance.
return function(r,E,C,t,out)
  local b=r.board
  local moves=b:legal(E.rules(r))
  local pos={}
  local function ix(s) return string.byte(s,1)-96+10*tonumber(s:sub(2,2)) end
  local val={P=100,N=318,B=337,R=506,Q=924,K=50000,p=100,n=318,b=337,r=506,q=924,k=50000}
  local keys={};local w,k; local count=0;local ours=0;local theirs=0
  for y=1,8 do for x=1,8 do
    local s=10*y+x
    local p=b:piece(string.char(96+x)..y)
    if p and val[p] then
      pos[s]=p; keys[#keys+1]=s; count=count+1
      if p=='K' then w=s elseif p=='k' then k=s
      elseif p:lower()==p then theirs=theirs+val[p] else ours=ours+val[p] end
    end
  end end
  local function rank(s) return math.floor(s/10) end
  local function file(s) return s%10 end
  local abs=math.abs
  local function center(s) return abs(file(s)-4.5)+abs(rank(s)-4.5) end
  local function dist(s,z) return math.max(abs(file(s)-file(z)),abs(rank(s)-rank(z))) end
  local straight={1,-1,10,-10}
  local diag={11,-11,9,-9}
  local all={1,-1,10,-10,11,-11,9,-9}
  local knight={21,-21,19,-19,12,-12,8,-8}
  local function on(s) return s>=11 and s<=88 and s%10>0 and s%10<9 end
  local function white(p) return p<='Z' end
  local function matches(p,side) return p and white(p)==side end
  local function hits(a,s)
    if a==s then return false end
    local id=pos[a]
    if not id then return false end
    local p=id:lower()
    local x,y=file(s)-file(a),rank(s)-rank(a)
    local dx,dy=abs(x),abs(y)
    if p=='p' then return dx==1 and y==(white(id) and 1 or -1) end
    if p=='n' then return dx*dy==2 end
    if p=='k' then return dx<=1 and dy<=1 end
    if not ((dx==dy and p~='r') or (dx*dy==0 and p~='b')) then return false end
    local step=(dx==0 and 0 or x/dx)+(dy==0 and 0 or 10*y/dy)
    for i=a+step,s-step,step do if pos[i] then return false end end
    return true
  end
  local function attacker(s,side)
    local best=999999; local z
    for i=1,#keys do local a=keys[i]
      if matches(pos[a],side) and val[pos[a]]<best and hits(a,s) then
        best=val[pos[a]];z=a
        if best==100 then return z end
      end
    end
    return z
  end
  local function trade(s,side,limit)
    if limit==0 or not pos[s] then return 0 end
    local a=attacker(s,side)
    if not a then return 0 end
    local p,q=pos[a],pos[s]
    pos[a],pos[s]=nil,p
    local gain=val[q]-trade(s,not side,limit-1)
    pos[a],pos[s]=p,q
    return math.max(0,gain)
  end
  local function exits(check,king)
    local n=0
    for _,d in ipairs(all) do
      local s=king+d
      if on(s) and not matches(pos[s],false) then
        local q=pos[s]
        pos[s],pos[king]='k',nil
        if not attacker(s,true) then n=n+1 end
        pos[s],pos[king]=q,'k'
      end
    end
    if n>0 then return n,true end
    local function relief(a,s,quiet)
      if not on(s) or matches(pos[s],false) or quiet and pos[s] then return false end
      local x,y=pos[a],pos[s]
      pos[s],pos[a]=x,nil
      local can=not attacker(king,true)
      pos[a],pos[s]=x,y
      return can
    end
    for _,a in ipairs(keys) do
      local p=pos[a]
      if matches(p,false) and p~='k' then
        if p=='p' then
          if relief(a,a-10,true) or rank(a)==7 and not pos[a-10] and relief(a,a-20,true) or pos[a-9] and relief(a,a-9) or pos[a-11] and relief(a,a-11) then return n,true end
        else
          for _,d in ipairs(p=='n' and knight or p=='b' and diag or p=='r' and straight or all) do
            local s=a+d
            while on(s) do
              if relief(a,s) then return n,true end
              if p=='n' or pos[s] then break end
              s=s+d
            end
          end
        end
      end
    end
    return n,false
  end
  local best,score=nil,-1e9
  t.seen=t.seen or {}
  local policy=t.i%3
  local plan=policy==0 and {'d2d4','c2c4','b1c3','g1f3','c1f4','e2e3','f1d3'} or policy==1 and {'e2e4','g1f3','f1c4','e1g1','d2d4','b1c3'} or {'e2e4','d2d4','b1c3','g1f3','c1f4','f1c4','e1c1'}
  if not w or not k then return moves[1] end
  for _,m in ipairs(moves) do
    local a,s=ix(m),ix(m:sub(3))
    local p,q=pos[a],pos[s]
    if p and white(p) and not matches(q,true) then
      local gain=(q and val[q] or 0)
      local z=gain+(math.random()-.5)*4
      local castle=p=='K' and abs(a-s)==2
      local rook=castle and (s==17 and 18 or 11)
      local rd=castle and (s==17 and 16 or 14)
      local ep=p=='P' and not q and file(s)~=file(a) and (s-10)
      if ep then pos[ep]=nil; z=z+100 end
      if castle then pos[rd],pos[rook]='R',nil;keys[#keys+1]=rd;z=z+62 end
      pos[s],pos[a]=p,nil
      if p=='P' and rank(s)==8 then pos[s]=m:sub(5,5):upper(); z=z+(val[pos[s]] or 100)-100 end
      if not q then keys[#keys+1]=s end
      local wk=p=='K' and s or w
      local check=attacker(k,true)
      local mobility,reply=exits(check,k)
      local worst,second,threat=0,0,0
      for _,h in ipairs(keys) do
        local id=pos[h]
        if id and id~='k' and id~='K' and white(id) then
          local loss=trade(h,false,5)
          if loss>worst then worst,second=loss,worst elseif loss>second then second=loss end
        elseif id and id~='k' and not white(id) and hits(s,h) then
          local fork=trade(h,true,4)
          if fork>threat then threat=fork end
        end
      end
      z=z-worst-0.15*second+math.min(threat*.10,68)
      if check then z=z+18+math.min(threat*.08,60) end
      if ours>theirs+275 and q then z=z+math.min(50,gain*.06) end
      if w==17 and pos[26]=='P' and pos[27]=='P' and pos[28]=='P' and m=='h2h3' then z=z+44 end
      if count>=12 then
        if p=='K' and not castle then z=z-40 end
        if p=='N' or p=='B' then
          z=z+4*(center(a)-center(s))
          if rank(a)==1 then z=z+26 end
        end
        if p=='Q' and t.j<8 then z=z-18 end
        if p=='P' and (file(s)==4 or file(s)==5) then z=z+13 end
        if p=='R' and (file(s)==4 or file(s)==5) then z=z+9 end
      else
        z=z+5*(center(a)-center(s))
        if p=='K' then z=z+18*(dist(w,k)-dist(s,k)) end
      end
      if p=='P' then z=z+rank(s)^2*.65+(count<12 and 18 or 0) end
      if theirs<800 then
        z=z-mobility*13
        if p=='K' then z=z+22*(dist(w,k)-dist(s,k)) end
        if p=='Q' or p=='R' then z=z-3*abs(dist(s,k)-2) end
      end
      if t.j<8 then for i,move in ipairs(plan) do if m==move then z=z+60-5*i end end end
      if t.last and t.last==m:sub(3,4)..m:sub(1,2) then z=z-55 end
      if t.seen[m] then z=z-50*t.seen[m] end
      if not reply then z=check and 1e6 or -1e5 end
      if z>score then best,score=m,z end
      if not q then keys[#keys]=nil end
      pos[a],pos[s]=p,q
      if castle then pos[rook],pos[rd]='R',nil;keys[#keys]=nil end
      if ep then pos[ep]='p' end
    end
  end
  best=best or moves[1]
  t.last=best
  t.seen[best]=(t.seen[best] or 0)+1
  return best
end
