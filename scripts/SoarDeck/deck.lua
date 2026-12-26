-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 bliatun-code and SoarDeck contributors.
-- SoarDeck: sailplane instrumentation for FrSky ETHOS.
-- Generated standalone main.lua has no runtime module dependencies.
-- SPDX-License-Identifier: MIT
-- Release form-owned upvalues without retargeting retained native setters.
local FormLifecycle = {}
function FormLifecycle.release(owner)
    if type(owner) ~= "table" then return end
    local releases = owner._deckFormReleases
    owner._deckFormReleases, owner._deckFormModel = nil, nil
    if releases then
        for index = 1, #releases do releases[index](); releases[index] = nil end
    end
end
function FormLifecycle.begin(owner, model, release)
    owner._deckFormModel, owner._deckFormReleases = model, {release}
end
function FormLifecycle.attach(owner, release)
    local releases = owner._deckFormReleases
    if releases then releases[#releases + 1] = release end
end
function FormLifecycle.modelChanged(owner, model)
    if owner._deckFormReleases and owner._deckFormModel ~= model then FormLifecycle.release(owner) end
end
function FormLifecycle.current(owner, generation, model, identity, valid)
    if not valid(owner) or not owner._deckFormReleases or owner.configGeneration ~= generation then return false end
    -- The active model cannot change inside the synchronous configure() build.
    -- Skip the native identity lookup there; later field callbacks check it fully.
    if owner._deckFormBuilding then return owner._deckFormModel == model end
    local actual = identity()
    return valid(owner) and owner._deckFormReleases ~= nil and owner.configGeneration == generation
        and owner._deckFormModel == model and actual == model
end
-- Model captured by the form under construction, else the caller's lookup.
function FormLifecycle.buildModel(owner, identity)
    if owner._deckFormBuilding and owner._deckFormReleases then return owner._deckFormModel end
    return identity()
end
-- ETHOS can keep menu and dialog functions after they close. Under the small loader
-- they become relays that let go of this file when it is released. Menu rows reuse
-- one relay per position; each dialog button gets its own and closes once released.
function FormLifecycle.relay(list, menu)
    local relay = FormLifecycle.loader and FormLifecycle.loader.relay
    if type(relay) == "function" and type(list) == "table" then
        for index, item in ipairs(list) do
            if menu then item[2] = relay(item[2], nil, index)
            else item.action = relay(item.action, true) end
        end
    end
    return list
end
function FormLifecycle.openDialog(options)
    FormLifecycle.relay(options.buttons)
    return form.openDialog(options)
end
-- A full-width text row on the same height as the native labels. A fixed height
-- cut off the lower part of letters such as g and p. Measured once per form.
local textY, textW, textH
function FormLifecycle.text(panel, message)
    local line = form.addLine("", panel)
    if not textY then
        local ok, slots = pcall(form.getFieldSlots, line, {0})
        local slot = ok and type(slots) == "table" and slots[1]
        if slot then textY, textW, textH = slot.y, slot.x + slot.w - 20, slot.h
        else textY, textW, textH = 0, 720, 30 end
    end
    return form.addStaticText(line, {x = 0, y = textY, w = textW, h = textH}, message)
end
function FormLifecycle.configure(owner, build, valid)
    if not valid(owner) then return end
    FormLifecycle.release(owner)
    local outer = owner._deckFormBuilding
    owner._deckFormBuilding, textY = true, nil
    local ok, problem = pcall(build, owner)
    owner._deckFormBuilding = outer
    if not ok then FormLifecycle.release(owner); error(problem, 0) end
end
-- SPDX-License-Identifier: MIT
-- Keep unresolved stored references distinct from an explicit user selection of None.
-- No lookup by a display label and no shared routing between widget instances.
local SourcePersistence = {}
function SourcePersistence.decode(raw, restore)
    local values, retained = {}, {}
    for key, value in pairs(raw) do
        local source = restore(value)
        values[key] = source
        if source == nil and value ~= nil and value ~= false and value ~= "" then
            retained[key] = value
        end
    end
    return values, retained
end
function SourcePersistence.value(owner, key, source, model)
    if source ~= nil and source ~= false then return source end
    if owner.sourceReadModel == model and owner.sourceFallback then
        local retained = owner.sourceFallback[key]
        if retained ~= nil then return retained end
    end
    return nil
end
function SourcePersistence.selected(owner, key)
    if owner.sourceFallback then owner.sourceFallback[key] = nil end
end
function SourcePersistence.notice(owner)
    return owner.sourceFallback and next(owner.sourceFallback) ~= nil
        and "Unavailable source selections retained. Reselect to change." or nil
end
-- SPDX-License-Identifier: MIT
-- One page for every telemetry source. Each source has one field here and none
-- elsewhere. A field always edits the widget's own link.
local SensorSetup = {}

local function readInfo(source)
    return source:name(), source:unit(), source:member(), source:options(), source:category()
end

local function sensorInfo(source)
    if type(source)~="userdata" and type(source)~="table" then return end
    local ok,name,unit,member,options,category=pcall(readInfo,source)
    if not ok or type(name)~="string" or name=="" or name=="---" or type(member)~="number"
        or category==nil or category==CATEGORY_NONE then return end
    return {source=source,name=name,unit=unit,member=member,options=options,category=category}
end

local function same(a,b)
    return a and b and a.member==b.member and a.options==b.options and a.name==b.name and a.unit==b.unit and a.category==b.category
end

-- Every telemetry sensor by member and by unit. ETHOS stops a press that runs too
-- many Lua instructions, and a model can have 100 sensors. Keep each loop short.
local function catalog()
    local ok, sources = pcall(system.getSources, CATEGORY_TELEMETRY_SENSOR)
    if not ok or type(sources)~="table" or #sources>128 then return end
    local byMember,byUnit,index,last={},{},0,#sources
    local function read()
        local list,kind=sources,CATEGORY_TELEMETRY_SENSOR
        while index<last do
            index=index+1
            local source=list[index]
            local name,unit,member=source:name(),source:unit(),source:member()
            if name~="" and name~="---" and member and source:category()==kind then
                local info={source=source,name=name,unit=unit,member=member,options=source:options(),category=kind,
                    tag=name:lower():gsub("[^%w]","")}
                byMember[member]=info
                if unit~=nil then
                    local bucket=byUnit[unit]
                    if bucket then bucket[#bucket+1]=info else byUnit[unit]={info} end
                end
            end
        end
    end
    -- An unreadable sensor ends the run. The next one goes on after it.
    for _=1,last do if pcall(read) then break end end
    return byMember,byUnit
end

local function oneOf(unit,a,b,c,d)
    return unit~=nil and (unit==a or unit==b or unit==c or unit==d)
end

local roleUnits={}
local function units(roles,...)
    local set={}
    for index=1,select("#",...) do
        local unit=select(index,...)
        if unit~=nil then set[#set+1]=unit end
    end
    for _,role in ipairs(roles) do roleUnits[role]=set end
end
units({"pack","rx1","rx2"},UNIT_VOLT,UNIT_MILLIVOLT)
units({"current","rxcurrent"},UNIT_AMPERE,UNIT_MILLIAMPERE)
units({"used","rxused"},UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR)
units({"rpm"},UNIT_RPM)
units({"rf"},UNIT_DB,UNIT_PERCENT)
units({"flow"},UNIT_MILLILITER_PER_MINUTE)
units({"temperature","escTemperature"},UNIT_CELSIUS,UNIT_FAHRENHEIT,UNIT_DEGREE_CELSIUS,UNIT_DEGREE_FAHRENHEIT)
units({"altitude"},UNIT_METER,UNIT_FOOT,UNIT_KILOMETER)
units({"vario"},UNIT_METER_PER_SECOND,UNIT_FOOT_PER_SECOND,UNIT_METER_PER_MINUTE,UNIT_FOOT_PER_MINUTE)
units({"airspeed","groundspeed"},UNIT_KILOMETER_PER_HOUR,UNIT_METER_PER_SECOND,UNIT_MILE_PER_HOUR,UNIT_KNOT)

local aliases={}
local function names(role, words)
    local set={}
    for name in words:gmatch("%S+") do set[name]=true end
    aliases[role]=set
end
names("pack","escvoltage escvolt escv packvoltage packvolt flightbatteryvoltage vfas")
names("current","esccurrent esca packcurrent flightbatterycurrent curr current")
names("used","escconsumption escconsumed escmah packconsumption consumedmah consumption capa")
names("rxcurrent","rxcurrent rxtotalcurrent")
names("rxused","rxconsumption rxconsuption rxconsumed rxtotalconsumed rxmah consumption consumedmah")
names("rx1","rxbatt rxbt rxvoltage rxbattery rxbatt1 rx1voltage rxvoltage1")
names("rx2","rxbatt2 rx2voltage rxvoltage2")
names("escTemperature","esctemp esctemperature")
names("altitude","alt altitude baroalt baroaltitude gpsalt gpsaltitude galt")
names("vario","vario vspeed verticalspeed vspd climbrate")
names("airspeed","airspeed pitot pitotairspeed aspd")
names("groundspeed","gpsspeed groundspeed gpsgroundspeed gspd")
names("genericCurrent","current curr")
names("genericUsed","consumedmah consumption capa")
names("genericRxUsed","consumedmah consumption")
names("engineTemp","enginetemperature enginetemp aestemp cht")
names("flow","aesflow fuelflow flow")
names("percent","batterypercent batteryremaining soc")

local function match(sensor, role)
    local u,n=sensor.unit,sensor.tag
    if role=="rf" then
        return (u==UNIT_DB and n:match("^rssi[%dgmhz]*$"))
            or (u==UNIT_PERCENT and n:match("^vfr[%dgmhz]*$"))
    elseif role=="rpm" or role=="temperature" then
        return true
    end
    return aliases[role][n]
end

-- The unit gives the measurement type, but several roles share the same
-- unit. Offer unit-only matches as manual choices when no role name matches.
local function sameMeasurement(sensor,role)
    local u,n=sensor.unit,sensor.tag
    if role=="flow" then
        return u==UNIT_MILLILITER_PER_MINUTE and not n:find("max",1,true)
            and not n:find("avg",1,true) and not n:find("average",1,true) and not n:find("minflow",1,true)
    elseif role=="pack" or role=="rx1" or role=="rx2" then
        if not oneOf(u,UNIT_VOLT,UNIT_MILLIVOLT) then return false end
        if n:match("cell%d*$") or n:match("^cell%d*voltage$") or n:match("^tx") then return false end
        if role=="pack" then return not n:match("^rx") end
        return not match(sensor,"pack") and not match(sensor,role=="rx1" and "rx2" or "rx1")
    elseif role=="current" or role=="rxcurrent" then
        if not oneOf(u,UNIT_AMPERE,UNIT_MILLIAMPERE) then return false end
        if role=="current" then return not n:match("^rx") end
        return not n:match("^esc") and not n:match("^pack")
    elseif role=="used" or role=="rxused" then
        if not oneOf(u,UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR) then return false end
        if role=="used" then return not n:match("^rx") end
        return not n:match("^esc") and not n:match("^pack")
    elseif role=="altitude" then
        return oneOf(u,UNIT_METER,UNIT_FOOT,UNIT_KILOMETER) and not n:find("dist",1,true)
    elseif role=="vario" then
        return oneOf(u,UNIT_METER_PER_SECOND,UNIT_FOOT_PER_SECOND,UNIT_METER_PER_MINUTE,UNIT_FOOT_PER_MINUTE)
            and not match(sensor,"airspeed") and not match(sensor,"groundspeed")
    elseif role=="airspeed" or role=="groundspeed" then
        return oneOf(u,UNIT_KILOMETER_PER_HOUR,UNIT_METER_PER_SECOND,UNIT_MILE_PER_HOUR,UNIT_KNOT)
            and not match(sensor,"vario") and not match(sensor,role=="airspeed" and "groundspeed" or "airspeed")
    end
    return false
end

local function manualOnly(row, sensor)
    local n=sensor.tag
    return (row.role=="current" and aliases.genericCurrent[n])
        or (row.role=="used" and aliases.genericUsed[n])
        or (row.role=="rxused" and aliases.genericRxUsed[n])
        or (row.role=="temperature" and not aliases.engineTemp[n])
end

local function readStringUnit(source) return source:stringUnit() end
local function readState(source) return source:state() end
local function readAge(source) return source:age() end
local function readUnit(source) return source:unit(),source:category() end
local function readKind(source) return source:category(),source:options() end
local function choice(value)
    if value==nil or value==false or value=="" then return false end
    local ok,category=pcall(readKind,value)
    return not (ok and CATEGORY_NONE~=nil and category==CATEGORY_NONE) and value
end

-- The same unit rules as the instruments use. GasDeck accepts explicit flow and
-- volume overrides; VoltDeck and GasDeck also read sources without a unit.
local function fits(cfg,role,source,unit,smart)
    if role=="remaining" then role=cfg.fuelMethod==4 and "percent" or "volume" end
    if cfg.fuelMethod and (role=="volume" or role=="flow" or role=="temperature") then
        local ok,label=pcall(readStringUnit,source)
        label=ok and type(label)=="string" and label:lower():gsub("%s","") or ""
        if role=="volume" then return cfg.volumeUnit~=1 or label=="l" or label=="ml" or label=="litre"
        elseif role=="flow" then return cfg.flowUnit~=1 or label=="ml/min" or label=="ml/m" or label=="ml/minute"
            or label=="l/m" or label=="l/min" or label=="ml/s" end
        label=label:gsub("[^a-z]","")
        return label=="c" or label=="f" or label=="celsius" or label=="fahrenheit"
    end
    if unit==UNIT_NONE and not smart and not cfg.modelType and role~="rf" then
        if role~="percent" then return true end
        local ok,label=pcall(readStringUnit,source)
        return ok and type(label)=="string" and label:gsub("%s","")=="%"
    end
    local allowed=roleUnits[role]
    if not allowed or #allowed==0 then return true end
    for _,value in ipairs(allowed) do if unit==value then return true end end
    return false
end

-- A check of the links in use when Configure opens and after each choice. It
-- never searches the sensor list. need(key): true is required, false is unused.
local function diagnosis(owner,rows,sourceFor,options)
    local cfg=owner.cfg or owner
    local count,first=0,nil
    local function problem(label,reason)
        count=count+1
        if not first then first=label.." - "..reason end
    end
    local function inspect(row,need)
        local key,label,role=row.key,row.label,row.role
        local s=sourceFor(key)
        if not s then
            if need then problem(label,"missing") end
            return
        end
        local info=sensorInfo(s)
        if not info then problem(label,"unavailable");return end
        local smart=cfg.batteryMethod==4 and (role=="pack" or role=="used" or role=="current")
            or cfg.fuelMethod and key:match("^rx[12]") and cfg[key:sub(1,3).."Method"]==4
        if info.category~=CATEGORY_TELEMETRY_SENSOR then
            if smart then problem(label,"telemetry required") end
            return
        end
        if role~="custom" and not fits(cfg,role,s,info.unit,smart) then problem(label,"wrong unit");return end
        local ok,on=pcall(readState,s)
        if not ok or on==false then problem(label,"offline");return end
        local valid,age=pcall(readAge,s)
        if smart and (not valid or type(age)~="number" or age~=age) or
            valid and type(age)=="number" and (age<0 or age>(cfg.freshSeconds or 3)*1000) then problem(label,"stale") end
    end
    for _,row in ipairs(rows) do
        if not row.active or options.active(row.key) then
            local need=options.need(row.key)
            if need~=false then inspect(row,need) end
        end
    end
    return first and ("Check "..count.." | "..first) or "No missing sensors."
end
units({"percent"},UNIT_PERCENT)
units({"cell"},UNIT_VOLT,UNIT_MILLIVOLT)
local DEFAULT_HINT="Suggest fills empty fields. Your own choices save at once."
local function amount(n,word) return n.." "..word..(n==1 and "" or "s") end

-- Returns two functions. The first adds one source field: key, label, role and
-- flags. The second completes the page. Role "custom" takes any source. Flags:
--   "active" the field follows options.active(key)
--   "own"    the pilot chooses it, it is never suggested
--   "copy"   it may show a sensor that another field also uses
-- options: bind(field,active), active(key), need(key), choose(role), advanced,
-- hint (no mAh sensor found), review(found) and methods(sources,changes).
-- ETHOS before 26.2 has no sensor list. There, and with All source types, each
-- field is the ordinary source field and nothing else on this page is built.
function SensorSetup.open(owner,panel,current,sourceFor,apply,options)
    local discover=CATEGORY_TELEMETRY_SENSOR~=nil and type(system.getSources)=="function" and type(form.addSensorField)=="function"
    local suggest=discover and not (options.advanced and owner.anySource)
    local cfg=owner.cfg or owner
    local rows,fields,filters=suggest and {},suggest and {},suggest and {}
    local picks,review
    local function filter(role)
        local accept=filters[role]
        if not accept then
            accept=function(source)
                local ready,unit,category=pcall(readUnit,source)
                -- Not a sensor: let the empty choice of the list through.
                return not ready or category~=CATEGORY_TELEMETRY_SENSOR or fits(cfg,role,source,unit)
            end
            filters[role]=accept
        end
        return accept
    end
    local function add(key,label,role,flags)
        local active=flags~=nil and flags:find("active",1,true)~=nil
        local function get()
            if not current() then return nil end
            local pick=picks and picks[key]
            if pick then return pick.source end
            local source=sourceFor(key)
            -- A retained stored name is text. Native fields accept only a source.
            return type(source)~="string" and source or nil
        end
        local function set(value)
            if not current() or active and not options.active(key) then return end
            local source=choice(value)
            if not current() then return end
            SourcePersistence.selected(owner,key)
            if picks then picks[key]=nil end
            apply({[key]=source},{})
            if review and current() then review() end
        end
        local line=form.addLine(label,panel)
        local field
        if suggest then
            if role~="custom" then
                local info=sensorInfo(sourceFor(key))
                -- Keep other source types and derived options such as Max editable.
                if not info or info.category==CATEGORY_TELEMETRY_SENSOR and (info.options or 0)==0 then
                    field=form.addSensorField(line,nil,get,set,filter(role))
                end
            end
            rows[#rows+1]={key=key,label=label,role=role,active=active,
                own=flags~=nil and flags:find("own",1,true)~=nil,copy=flags~=nil and flags:find("copy",1,true)~=nil}
        end
        field=field or form.addSourceField(line,nil,get,set)
        if active then options.bind(field,function() return options.active(key) end) end
        if fields then fields[#fields+1]=field end
    end
    local function types()
        if discover and options.advanced then
            form.addBooleanField(form.addLine("All source types",panel),nil,
                function() return current() and owner.anySource==true or false end,
                function(value) if current() then owner.anySource=value==true end end)
            FormLifecycle.text(panel,"All source types applies when Configure reopens.")
        end
    end
    FormLifecycle.attach(owner,function()
        picks,review,rows,fields,filters,options,owner,cfg=nil,nil,nil,nil,nil,nil,nil,nil
    end)
    if not suggest then return add,types end

    -- Suggestions. The draft lives only as long as this form, is shown in the
    -- same fields, and is stored only after the dialog has confirmed it.
    local states,known,remap,pending,open,status,hint,feedback
    local function on(row) return not row.active or options.active(row.key) end
    local function sourceState(source,byMember)
        if not source then return end
        local info=sensorInfo(source)
        if not info then return "Unavailable",nil end
        if info.category~=CATEGORY_TELEMETRY_SENSOR then return info.name,info end
        local sensor=byMember and byMember[info.member]
        -- Existing derived telemetry options are valid even when the catalog
        -- only lists their base sensor. Never use telemetry freshness here.
        if not byMember or (sensor and sensor.name==info.name) then return info.name,info end
        return "Unavailable",nil
    end
    -- Keep the current links until the entire plan has been checked. During a
    -- remap, two mapped sensors may have swapped slots after ETHOS discovery.
    local function stateFor(byMember,editing,release)
        local snapshot,used={},{}
        for i,row in ipairs(rows) do
            local source=sourceFor(row.key)
            local label,info=sourceState(source,byMember)
            local occupied=info or (byMember and sensorInfo(source))
            local member=occupied and occupied.category==CATEGORY_TELEMETRY_SENSOR and occupied.member
            local telemetry=info and info.category==CATEGORY_TELEMETRY_SENSOR
            local editable=editing and row.role~="custom" and not row.own and (not info or telemetry) and on(row)
            snapshot[i]={source=source,label=label,replaceable=source~=nil and info==nil,info=info,editable=editable,member=member}
            if member and not row.copy and not editable and (telemetry or editing or release) and not (release and release[i]) then
                used[member]=true
            end
        end
        return snapshot,used
    end
    local function put(line,message)
        if line and type(line.value)=="function" then line:value(message) end
    end
    local function show(message,detail)
        if not current() then return end
        put(status,message)
        put(hint,detail or DEFAULT_HINT)
        put(feedback,message)
    end
    local function refresh()
        if not current() then return end
        for i,row in ipairs(rows) do
            local enabled=on(row)
            -- A sensor field shows a value set by a script at its next repaint.
            -- Turning it off and on asks for one now.
            fields[i]:enable(not enabled);fields[i]:enable(enabled)
        end
    end
    local function clear(message)
        picks,pending,remap=nil,nil,nil
        refresh()
        show(message)
    end
    local function suggested(count)
        return amount(count,remap and "change" or "sensor").." suggested. Not saved until Apply."
    end
    -- Fields with several possible sensors, until each has got one.
    local function leftOpen()
        local labels={}
        for _,i in ipairs(open) do
            if not states[i].source or states[i].replaceable then labels[#labels+1]=rows[i].label end
        end
        if #labels>0 then
            return "Choose yourself: "..table.concat(labels,", ",1,math.min(3,#labels))..(#labels>3 and " +"..(#labels-3) or "")
        end
    end
    review=function()
        pending=nil
        local left=0
        if picks then
            states=stateFor(known,remap)
            for _ in pairs(picks) do left=left+1 end
        end
        show(left>0 and suggested(left) or diagnosis(owner,rows,sourceFor,options),picks and leftOpen())
    end
    -- The first free sensor for a role, and true when it is the only one with a
    -- fitting name. Several names, or only the unit, leave the choice to the pilot.
    local function candidate(role,byUnit,used)
        local fitting,allowed,first=aliases[role],roleUnits[role] or {},nil
        for _,unit in ipairs(allowed) do
            for _,sensor in ipairs(byUnit[unit] or {}) do
                if (fitting and fitting[sensor.tag] or not fitting and match(sensor,role)) and not used[sensor.member] then
                    if first then return first,false end
                    first=sensor
                end
            end
        end
        if first then return first,true end
        for _,unit in ipairs(allowed) do
            for _,sensor in ipairs(byUnit[unit] or {}) do
                if not used[sensor.member] and sameMeasurement(sensor,role) then return sensor,false end
            end
        end
    end
    local function scan(editing)
        if not current() then return end
        local byMember,byUnit=catalog()
        if not current() then return end
        if not byMember then clear("Sensor list unavailable. Choose in the fields.");return end
        local used
        picks,pending,remap,known,open={},nil,editing,byMember,{}
        states,used=stateFor(byMember,editing)
        local ready,found,missing,matches=0,{},false,{}
        for i,row in ipairs(rows) do
            local state,role=states[i],row.role
            if state.source and not state.replaceable then found[role]=true end
            if role~="custom" and not row.own and (state.editable or not state.source or state.replaceable) and on(row) then
                local result=matches[role]
                if not result then
                    result={candidate(role,byUnit,used)}
                    matches[role]=result
                end
                local first,certain=result[1],result[2]
                if first then found[role]=true end
                local keep=state.replaceable and not remap
                if remap and state.info then
                    -- Keep offline sensors and derived options, unless the unit cannot be used.
                    local online,on=pcall(readState,state.source)
                    keep=(state.info.options or 0)~=0 or same(state.info,first)
                        or (not online or on~=true) and fits(cfg,role,state.source,state.info.unit)
                end
                if certain and not keep and not manualOnly(row,first) and not (options.choose and options.choose(role)) then
                    picks[row.key]=first
                    ready=ready+1
                elseif first and (not state.source or state.replaceable) then open[#open+1]=i
                elseif not first and not state.source and (role=="used" or role=="rxused") then missing=true end
            end
        end
        -- Drop suggestions that reuse kept links, including chains. Leave swaps intact.
        local changed
        repeat
            changed=false
            for i,state in ipairs(states) do
                if not picks[rows[i].key] and state.member and not rows[i].copy then used[state.member]=true end
            end
            for key,sensor in pairs(picks) do
                if used[sensor.member] then
                    picks[key]=nil
                    ready=ready-1
                    changed=true
                end
            end
        until not changed
        refresh()
        local detail
        if missing and (found.pack or found.rx1 or found.rx2) and (found.current or found.rxcurrent) then detail=options.hint
        else detail=leftOpen() end
        show(ready>0 and suggested(ready)
            or #open>0 and "No certain match."
            or remap and "No changes suggested." or "No new matches. Try Remap.",
            detail or options.review and options.review(found))
    end
    local function methodPlan(changes,snapshot)
        if not options.methods or remap then return {},nil end
        local sources={}
        for i,row in ipairs(rows) do
            if not snapshot[i].replaceable then sources[row.key]=snapshot[i].source end
        end
        for key,source in pairs(changes) do sources[key]=source end
        return options.methods(sources,changes)
    end
    local function confirm()
        if not current() then return end
        if not picks then show("Press Suggest or Remap first.");return end
        local proposed,release,chosen,seen,count,replaced={},{},{},{},0,0
        for i,row in ipairs(rows) do
            local sensor=picks[row.key]
            if sensor then
                if seen[sensor.member] then show("Two fields have the same sensor. Choose in the fields.");return end
                seen[sensor.member],release[i],chosen[i]=true,true,sensor
                proposed[row.key]=sensor.source
                count=count+1
                if states[i].source then replaced=replaced+1 end
            end
        end
        for i,state in ipairs(states) do
            if not release[i] and state.member and not rows[i].copy and seen[state.member] then
                show("Already linked to "..rows[i].label..". Choose in the fields.")
                return
            end
        end
        local updates,methodMessage=methodPlan(proposed,states)
        local originals,methodCount={},0
        for key in pairs(updates) do originals[key]=owner[key];methodCount=methodCount+1 end
        if count==0 and methodCount==0 then show("No suggestions to save.");return end
        local message=remap and string.format("Add %d, replace %d. Only this widget's sensor links will change.",count-replaced,replaced)
            or (count>0 and "Save "..amount(count,"suggested sensor")..". " or "")..(methodMessage or "Other fields stay as they are.")
        local before,token=states,{}
        pending=token
        FormLifecycle.openDialog({title=remap and "Remap sensors?" or "Use sensor suggestions?",message=message,
            buttons={{label="Cancel",action=function() if pending==token then pending=nil end;return true end},
                {label=remap and "Apply changes" or "Use suggestions",action=function()
                    if not current() or pending~=token then return true end
                    pending=nil
                    local byMember=catalog()
                    if not current() then return true end
                    if not byMember then clear("Sensor list unavailable. No changes.");return true end
                    if remap then
                        for id,now in pairs(byMember) do
                            local info=known[id]
                            if not info or now.name~=info.name or now.unit~=info.unit or now.options~=info.options then
                                clear("Sensor list changed. Remap again.");return true
                            end
                        end
                        for id in pairs(known) do
                            if not byMember[id] then clear("Sensor list changed. Remap again.");return true end
                        end
                    end
                    local latest,used=stateFor(byMember,false,remap and release)
                    if not current() then return true end
                    local changes,valid={},true
                    for i,sensor in pairs(chosen) do
                        local state,row,now=latest[i],rows[i],byMember[sensor.member]
                        if state.source==before[i].source and (not state.source or state.replaceable or before[i].editable)
                            and on(row) and not used[sensor.member] and same(now,sensor) then
                            changes[row.key]=now.source
                        else valid=false end
                    end
                    local nextUpdates,nextMessage=methodPlan(changes,latest)
                    if nextMessage~=methodMessage then valid=false end
                    for key,value in pairs(updates) do
                        if owner[key]~=originals[key] or nextUpdates[key]~=value then valid=false end
                    end
                    for key in pairs(nextUpdates) do if updates[key]==nil then valid=false end end
                    -- Existing sources used by a method proposal must also stay
                    -- identified and unchanged while the confirmation is open.
                    if methodCount>0 or remap then
                        for i,state in ipairs(before) do
                            if state.source~=latest[i].source or state.label~=latest[i].label or state.member~=latest[i].member
                                or state.replaceable~=latest[i].replaceable
                                or state.info and not same(state.info,latest[i].info) then valid=false end
                        end
                    end
                    if not current() then return true end
                    if valid then
                        for key in pairs(changes) do SourcePersistence.selected(owner,key) end
                        local done=remap and "Sensor links updated." or "Suggestions saved."
                        apply(changes,updates)
                        if current() then clear(done) end
                    else clear("No changes. Find sensors again.") end
                    return true
                end}}})
    end
    local function pair(label,first,press,second,other)
        local line=form.addLine(label,panel)
        local ready,slots=pcall(form.getFieldSlots,line,{0,0})
        ready=ready and type(slots)=="table"
        form.addButton(line,ready and slots[1] or nil,{text=first,press=press})
        -- Without slots a second button would cover the first one.
        if not ready then line=form.addLine("",panel) end
        form.addButton(line,ready and slots[2] or nil,{text=second,press=other})
    end
    pair("Find sensors","Suggest",function() scan(false) end,"Remap",function() scan(true) end)
    status=FormLifecycle.text(panel,"")
    hint=FormLifecycle.text(panel,DEFAULT_HINT)
    FormLifecycle.attach(owner,function()
        states,known,remap,pending,open,status,hint,feedback=nil,nil,nil,nil,nil,nil,nil,nil
    end)
    return add,function()
        put(status,diagnosis(owner,rows,sourceFor,options))
        feedback=FormLifecycle.text(panel,"No suggestions yet.")
        pair("Suggestions","Apply...",confirm,"Clear",function() if current() then clear("Suggestions cleared.") end end)
        types()
    end
end
-- SPDX-License-Identifier: MIT
-- One volatile session per pack. Never write these values to widget storage.
local SmartFuel={}
do
    local levels={0,3,6,10,15,20,25,30,40,50,60,65,70,80,90,100}
    local curves={
        {3300,3541,3618,3658,3695,3721,3747,3761,3778,3802,3863,3899,3929,3991,4076,4176},
        {3300,3571,3651,3675,3710,3743,3761,3770,3790,3825,3914,3953,3990,4088,4197,4313}
    }
    local function estimate(chem,mv)
        local c=curves[chem]
        if mv<=c[1] then return 0 end
        for i=2,#c do
            if mv<=c[i] then
                return math.floor(100*(levels[i-1]+(levels[i]-levels[i-1])*(mv-c[i-1])/(c[i]-c[i-1]))+0.5)
            end
        end
        return 10000
    end
    local function number(v) return type(v)=="number" and v>=0 and v<math.huge end
    local function online(src,seconds)
        if src:state()~=true then return false end
        local age=src:age()
        return number(age) and age<=seconds*1000
    end
    function SmartFuel.fresh(src,seconds)
        local ok,valid=pcall(online,src,seconds or 2)
        return ok and valid
    end
    local function matches(x,y)
        return x:category()==y:category() and x:member()~=nil and x:member()==y:member()
            and (x:options() or 0)==(y:options() or 0)
    end
    function SmartFuel.sameSource(x,y)
        if not x or not y then return false end
        if x==y then return true end
        local ok,result=pcall(matches,x,y)
        return ok and result
    end
    local function sample(src,seconds,unit,alternate,factor)
        if src:category()~=CATEGORY_TELEMETRY_SENSOR or not online(src,seconds) then return end
        local u,v=src:unit(),src:value()
        if u==nil or not number(v) then return end
        if u==unit then return v elseif u==alternate and number(v*factor) then return v*factor end
    end
    local function read(src,...)
        if not src then return end
        local ok,v=pcall(sample,src,...)
        if ok then return v end
    end
    local function clear(s)
        s.since,s.low,s.high,s.referenceBP,s.difference,s.unstable=nil,nil,nil,nil,nil,nil
        s.start,s.atStart,s.lastGood=nil,nil,nil
        s.startPercent,s.partial,s.accepted,s.band,s.alert=nil,nil,nil,nil,nil
        s.epoch=(s.epoch or 0)+1
    end
    local function wait(s,reason,status)
        s.reason,s.status=reason,status
        return s
    end
    -- The start band belongs to the connection. Load and voltage recovery
    -- never reclassify it. The normal reserve alarm uses the live percentage.
    local function show(s)
        s.remaining=math.max(0,s.start-(s.used-s.atStart))
        s.percent=math.floor(100*s.remaining/s.capacity+0.5)
        s.ready=true
        if s.partial then
            if s.startPercent<s.critical then
                s.band,s.alert,s.accepted="red",2,nil
                return wait(s,"ready","LOW START")
            elseif s.startPercent<s.warn and not s.accepted then
                s.band,s.alert="yellow",1
                return wait(s,"ready","ACCEPT PACK")
            end
            s.band,s.alert="green",nil
        end
        return wait(s,"ready","SMART EST")
    end
    local function lock(s,partial)
        s.start=math.min(s.capacity*s.referenceBP/10000,s.capacity-s.used)
        s.atStart,s.reset,s.returnAt=s.used,nil,nil
        s.startPercent=math.floor(100*s.start/s.capacity+0.5)
        s.partial,s.accepted=partial,nil
        s.epoch=s.epoch+1
        return show(s)
    end
    local function update(s,now,a,reviewing)
        s.ready,s.percent,s.remaining,s.band,s.alert=false,nil,nil,nil,nil
        local warn,critical=a.warn or 70,a.critical or 50
        if not number(warn) or not number(critical) or warn>100 or critical<1 or critical>=warn
            or warn%1~=0 or critical%1~=0 then warn,critical=70,50 end
        if s.warn~=warn or s.critical~=critical then
            s.warn,s.critical=warn,critical
            s.epoch=(s.epoch or 0)+1
        end
        local cap,cells,chem=a.capacity,a.cells,a.chemistry
        local v,i,m=a.voltageSource,a.currentSource,a.consumptionSource
        local fresh=a.fresh or 2
        s.voltage=read(v,fresh,UNIT_VOLT,UNIT_MILLIVOLT,0.001)
        s.current=read(i,fresh,UNIT_AMPERE,UNIT_MILLIAMPERE,0.001)
        s.used=read(m,fresh,UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR,1000)
        local changed=s.model~=a.model or s.identity~=a.identity or cap~=s.capacity or cells~=s.cells or chem~=s.chemistry
            or v~=s.v or i~=s.i or m~=s.m
        if changed then
            clear(s)
            s.v,s.i,s.m,s.model,s.identity=v,i,m,a.model,a.identity
            s.capacity,s.cells,s.chemistry=cap,cells,chem
            s.last,s.reset,s.zero,s.offline,s.returnAt=nil,nil,nil,nil,nil
        end
        if not number(now) or not number(cap) or cap==0 or not number(cells) or cells<1 or cells%1~=0 or not curves[chem] then
            clear(s)
            return wait(s,"setup","CHECK PACK")
        end
        if a.valid==false or not a.model or a.model=="" then
            clear(s)
            return wait(s,"invalid",a.problem or "CHECK INPUTS")
        end
        -- Require an observed loss of pack voltage. A slow menu or a missing
        -- current sensor alone is not evidence of a disconnection. Some ESCs
        -- keep reporting a small residual voltage after the pack is unplugged.
        local delay=a.delay or 10
        -- Keep a qualified pack through a current/mAh outage. A gap in
        -- wakeups is different: we could have missed a battery swap.
        local previousPoll=s.polledAt
        s.polledAt=now
        local powered=s.voltage and s.voltage>1
        if not powered and (not s.offline or now<s.offline) then s.offline=now end
        if s.offline and now-s.offline>=delay then
            if s.returnAt~=true then
                clear(s)
                s.last,s.reset,s.zero,s.returnAt=nil,nil,nil,true
            end
        elseif s.lastGood and (now<s.lastGood or (previousPoll and now<previousPoll) or (not reviewing and
            ((s.start and now-(previousPoll or s.lastGood)>=delay) or (not s.start and now-s.lastGood>1)))) then
            clear(s)
            s.zero=nil
        end
        if powered then s.offline=nil end
        -- At reconnect the first frames can contain the previous mAh value.
        -- Start a bounded grace period only with the first complete sample.
        -- Only one return to a measured zero at idle qualifies. Never treat
        -- an in-session rollback as a fresh pack, even during a second glide.
        local idle=a.idle or math.min(1.5,math.max(0.3,3*cap/20000))
        if s.returnAt then
            if (s.returnAt~=true and (now<s.returnAt or now-s.returnAt>3))
                or (powered and s.current and (s.current>idle+0.000001 or (s.used and a.ground~=true))) then
                s.returnAt=nil
            elseif powered and s.used then
                if s.used==0 then
                    if s.last then clear(s) end
                    s.last,s.zero,s.returnAt=nil,true,nil
                elseif s.current and s.returnAt==true then
                    s.returnAt=now
                end
            end
        end
        if powered and s.used and s.returnAt~=true then
            if s.zero==nil then s.zero=s.used==0 end
            if s.last and s.used<s.last then
                clear(s)
                s.reset,s.zero,s.returnAt=true,false,nil
            end
            s.last=s.used
        end
        if not powered or not s.current or not s.used then
            if not s.start then clear(s) end
            if not powered then return wait(s,"voltage","NO VOLTAGE") end
            if not s.current then return wait(s,"current","NO CURRENT") end
            return wait(s,"counter","NO mAh")
        end
        s.lastGood=now
        if s.start then return show(s) end
        if a.ground~=true or s.current>0.000001+idle then
            clear(s)
            return wait(s,"idle",a.ground~=true and (a.idleStatus or "WAIT FOR IDLE") or "HIGH CURRENT")
        end
        local mv=s.voltage*1000/cells
        if mv<3000 or mv>(chem==1 and 4350 or 4500) or s.used>cap then
            clear(s)
            return wait(s,"range",s.used>cap and "CHECK mAh" or "CHECK CELLS")
        end
        local low,high=math.min(s.low or mv,mv),math.max(s.high or mv,mv)
        if (high-low)*cells>200.000001 then
            clear(s)
            s.unstable=now
            low,high=mv,mv
        end
        s.low,s.high,s.since=low,high,s.since or now
        if now-s.since<10 then
            local status=s.unstable and now-s.unstable<1 and "VOLT UNSTABLE"
                or "CHECKING PACK "..math.ceil(10-(now-s.since)).."s"
            return wait(s,"checking",status)
        end
        local ref,upper=estimate(chem,low),estimate(chem,high)
        local meter=10000*(1-s.used/cap)
        s.referenceBP=ref
        s.difference=math.max(math.abs(meter-ref),math.abs(meter-upper))
        -- A newly selected meter may already be counting on a partially
        -- charged pack. After the full idle check, use the lower estimate
        -- and the same start warnings as a measured zero. A counter that
        -- went backwards in this session is not a new start.
        if s.zero and not s.reset then return lock(s,true) end
        if s.difference>2000.000001 then
            if s.reset then
                s.lossDelay=delay
                return wait(s,"blocked","SMART BLOCKED")
            end
            -- A review dialog for a different reading cannot authorize this one.
            if reviewing then return wait(s,"checking","CHECK AGAIN") end
            return lock(s,true)
        end
        if s.reset or s.difference>1000.000001 or reviewing then
            return wait(s,"review",s.reset and "COUNTER RESET" or "SMART REVIEW")
        end
        return lock(s)
    end
    function SmartFuel.update(s,now,a) return update(s,now,a,false) end
    function SmartFuel.review(s)
        if not s or not s.referenceBP or not s.used or not (s.ready or s.reason=="review" or s.reason=="blocked") then
            return s and s.status or "CHECKING PACK"
        end
        local message=string.format("%.3f V/cell ~%.1f%%. Meter %.0f mAh.",s.low/1000,s.referenceBP/100,s.used)
        if s.band=="yellow" then
            if s.percent<s.critical then
                return string.format("Now %d%%, below %d%%. Cannot accept this pack.",s.percent,s.critical)
            end
            return string.format("Started at %d%%. Now %d%%. Accept this pack and silence the start warning?",s.startPercent,s.percent),
                {owner=s,epoch=s.epoch,time=s.lastGood,partial=true,voltage=s.voltage}
        end
        if s.band=="red" then
            return string.format("Started at %d%%, below %d%%. Start alarm cannot be silenced. Now %d%%.",s.startPercent,s.critical,s.percent)
        end
        if s.ready then
            return message..string.format(" Start %.1f%%. Used %.0f mAh since start.",100*s.start/s.capacity,s.used-s.atStart)
        end
        if s.reason=="blocked" then
            return string.format("Counter fell. Check mAh source. On ground, unplug pack and wait for NO VOLTAGE for %d s before reconnecting.",s.lossDelay)
        end
        local why=s.reset and "Meter reset." or "10-20 points apart."
        return message..string.format(" %s Accept %.1f%%?",why,math.min(s.referenceBP/100,100*(1-s.used/s.capacity))),
            {owner=s,epoch=s.epoch,time=s.lastGood,low=s.low,high=s.high,used=s.used}
    end
    function SmartFuel.confirm(s,ticket,now,a)
        if not ticket or ticket.owner~=s or ticket.epoch~=s.epoch
            or not number(now) or now<ticket.time or now-ticket.time>60 then return false,"CHECK AGAIN" end
        ticket.owner=nil
        if ticket.partial then
            if not s.ready or s.band~="yellow" or a.ground~=true then return false,"CHECK AGAIN" end
            update(s,now,a,true)
            if ticket.epoch~=s.epoch or s.band~="yellow" or s.percent<s.critical then return false,"CHECK AGAIN" end
            local idle=a.idle or math.min(1.5,math.max(0.3,3*s.capacity/20000))
            if s.current>idle+0.000001
                or math.abs(ticket.voltage-s.voltage)>0.200001 then return false,"CHECK AGAIN" end
            -- No change to the voltage reference or mAh baseline on acceptance.
            s.accepted=true
            s.epoch=s.epoch+1
            show(s)
            return true,s.status
        end
        if s.reason~="review" then return false,"CHECK AGAIN" end
        -- ETHOS can pause wakeups during a dialog. Require the same measured
        -- window, meter, identity and ground checks before accepting its offer.
        update(s,now,a,true)
        if s.reason~="review" or ticket.epoch~=s.epoch or ticket.low~=s.low or ticket.high~=s.high
            or ticket.used~=s.used then return false,"CHECK AGAIN" end
        lock(s)
        return true,s.status
    end
    -- One cadence per widget. Two RX warnings share it, with critical priority.
    -- The second pip is deferred to a later poll instead of blocking ETHOS.
    function SmartFuel.beep(widget,now,first,second)
        local level=math.max(first and first.alert or 0,second and second.alert or 0)
        if level==0 then
            if not widget.smartToneAt then return end
            widget.smartToneAt,widget.smartToneLevel,widget.smartDouble=nil,nil,nil
            return
        end
        local at=widget.smartToneAt
        if not at or now<at or now-at>=5 then
            widget.smartToneAt,widget.smartToneLevel,widget.smartDouble=now,level,level==2
        elseif level==2 and widget.smartToneLevel==1 then
            widget.smartToneLevel=2
            if now-at<0.25 then widget.smartDouble=true;return end
            widget.smartToneAt,widget.smartDouble=now,true
        elseif widget.smartDouble and level==2 and now-at>=0.25 then
            widget.smartDouble=nil
        else
            if level==1 then widget.smartDouble=nil end
            return
        end
        if type(system.playTone)=="function" then pcall(system.playTone,1650,120,0) end
    end
end
-- SPDX-License-Identifier: MIT
-- True while a value stays at or below its limit. Servo load and sensor noise give
-- short dips, so it must stay there for hold seconds. It ends above limit + gap or
-- when the reading is lost. Pass negative numbers for an upper limit.
local function belowLimit(owner, slot, value, limit, gap, hold, clock)
    local states = owner.limitStates
    local state = states and states[slot]
    if value == nil or value > limit + gap or value > limit and not (state and state.on) then
        if state then states[slot] = nil end
        return false
    end
    if not state or clock < state.since then
        if not states then states = {}; owner.limitStates = states end
        state = {since = clock}
        states[slot] = state
    end
    if clock - state.since >= hold then state.on = true end
    return state.on == true
end
local VERSION = "2026.12-v3"
local Soar = (function()
    local M = {}
    function M.finite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end
    function M.clamp(n,a,b) return math.max(a,math.min(b,n)) end
    function M.now() local ok,n=pcall(os.clock); return ok and M.finite(n) and n or 0 end
    function M.valid(w) return type(w)=="table" and not w.destroyed and type(w.cfg)=="table" and type(w.data)=="table" end
    function M.call(fn,...) if type(fn)=="function" then local ok,a,b=pcall(fn,...); if ok then return a,b end end end
    -- Fixed readers: polling runs ten times per second, so no closure per source.
    local function readCategory(s) return s:category() end
    local function readSample(s) return s:value(),s:unit(),s:state(),s:category() end
    local function readAge(s) return s:age() end
    function M.freshGate(source,seconds)
        local ok,category=pcall(readCategory,source)
        return ok and category~=nil and category~=CATEGORY_NONE
            and (category~=CATEGORY_TELEMETRY_SENSOR or SmartFuel.fresh(source,seconds))
    end
    function M.selected(s)
        if s==nil or s==false or s=="" then return nil end
        local ok,c=pcall(readCategory,s)
        if ok and CATEGORY_NONE~=nil and c==CATEGORY_NONE then return nil end
        return (type(s)=="table" or type(s)=="userdata") and s or nil
    end
    function M.restore(s)
        if type(s)=="string" and s~="" then return M.selected(M.call(system.getSource,s)) end
        return M.selected(s)
    end
    function M.modelKey()
        local name=M.call(model.name) or "SoarDeck"
        local path=M.call(model.path)
        local id=M.call(model.id)
        return tostring(path or id or name),tostring(name)
    end
    function M.invalidate() if lcd and type(lcd.invalidate)=="function" then pcall(lcd.invalidate) end end
    function M.dirty() if model and type(model.dirty)=="function" then pcall(model.dirty) end end
    local function unitEquals(u,constant) return constant~=nil and u==constant end
    -- Canonical source units, never the source's translated display name.
    function M.sample(source,kind,maxAge)
        source=M.selected(source); if not source then return nil,"not-selected" end
        local ok,value,unit,state,category=pcall(readSample,source)
        if not ok or not M.finite(value) then return nil,"invalid" end
        local telemetry=category==CATEGORY_TELEMETRY_SENSOR
        -- For nontelemetry sources, state describes a condition, not numeric validity.
        if telemetry and state==false then return nil,"inactive" end
        if telemetry then
            -- Source:age() is milliseconds in all three supported ETHOS versions.
            local ageOK,age=pcall(readAge,source)
            if not ageOK or not M.finite(age) or age<0 or age>(maxAge or 3)*1000 then return nil,"stale" end
        end
        local factor
        if kind=="altitude" then
            if unitEquals(unit,UNIT_METER) then factor=1
            elseif unitEquals(unit,UNIT_FOOT) then factor=0.3048
            elseif unitEquals(unit,UNIT_KILOMETER) then factor=1000 end
        elseif kind=="vario" then
            if unitEquals(unit,UNIT_METER_PER_SECOND) then factor=1
            elseif unitEquals(unit,UNIT_METER_PER_MINUTE) then factor=1/60
            elseif unitEquals(unit,UNIT_FOOT_PER_SECOND) then factor=0.3048
            elseif unitEquals(unit,UNIT_FOOT_PER_MINUTE) then factor=0.3048/60 end
        elseif kind=="speed" then
            if unitEquals(unit,UNIT_KILOMETER_PER_HOUR) then factor=1
            elseif unitEquals(unit,UNIT_METER_PER_SECOND) then factor=3.6
            elseif unitEquals(unit,UNIT_MILE_PER_HOUR) then factor=1.609344
            elseif unitEquals(unit,UNIT_KNOT) then factor=1.852 end
        elseif kind=="voltage" then
            if unitEquals(unit,UNIT_VOLT) then factor=1 elseif unitEquals(unit,UNIT_MILLIVOLT) then factor=0.001 end
        elseif kind=="current" then
            if unitEquals(unit,UNIT_AMPERE) then factor=1 elseif unitEquals(unit,UNIT_MILLIAMPERE) then factor=0.001 end
        elseif kind=="capacity" then
            if unitEquals(unit,UNIT_MILLIAMPERE_HOUR) then factor=1 elseif unitEquals(unit,UNIT_AMPERE_HOUR) then factor=1000 end
        elseif kind=="percent" then if unitEquals(unit,UNIT_PERCENT) and value>=0 and value<=100 then factor=1 end
        elseif kind=="rf" then if unitEquals(unit,UNIT_DB) or unitEquals(unit,UNIT_PERCENT) then factor=1 end
        elseif kind=="timer" then if category==CATEGORY_TIMER or unitEquals(unit,UNIT_SECOND) then factor=1 end
        elseif kind=="control" then factor=1 end
        if not factor then return nil,"wrong-unit" end
        value=value*factor
        if not M.finite(value) then return nil,"invalid" end
        if (kind=="voltage" or kind=="capacity" or kind=="speed") and value<0 then return nil,"negative" end
        if kind=="altitude" and math.abs(value)>100000 then return nil,"range" end
        if kind=="vario" and math.abs(value)>200 then return nil,"range" end
        return value,nil,unit
    end
    return M
end)()

-- Inlined by the SoarDeck builder; engineering-unit inputs, no sensor/file I/O.
-- Qualification curves and boundaries mirror VoltDeck.lua / shared/core.lua.
local SoarBattery = (function()
    local M = {}
    local SOC = {0, 3, 6, 10, 15, 20, 25, 30, 40, 50, 60, 65, 70, 80, 90, 100}
    local OCV420 = {3300, 3541, 3618, 3658, 3695, 3721, 3747, 3761, 3778, 3802, 3863, 3899, 3929, 3991, 4076, 4176}
    local OCV435 = {3300, 3571, 3651, 3675, 3710, 3743, 3761, 3770, 3790, 3825, 3914, 3953, 3990, 4088, 4197, 4313}
    local TYPES = {
        {full = 4.20, empty = 3.30, curve = OCV420},
        {full = 4.35, empty = 3.40, curve = OCV435},
        {full = 4.20, empty = 3.00, curve = OCV420},
        {full = 3.65, empty = 2.80},
    }
    local CONFIG_KEYS = {"chemistry", "cellCount", "capacityMah", "batteryMethod", "endDelay", "idleCurrentFloor",
        "modelKey", "sessionKey", "sourceKey", "voltageSource", "currentSource",
        "consumptionSource", "percentSource", "voltageConfigured"}

    local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function round(v) return math.floor(v + 0.5) end
    local function positive(v) return finite(v) and v > 0 and v or nil end
    local function nonnegative(v) return finite(v) and v >= 0 and v or nil end
    local function validInteger(v, lo, hi) return finite(v) and v == math.floor(v) and v >= lo and v <= hi end
    local function sameConfig(a, b)
        if not a then return false end
        for _, k in ipairs(CONFIG_KEYS) do if a[k] ~= b[k] then return false end end
        return true
    end
    local function copyConfig(cfg)
        local c = {}
        for _, k in ipairs(CONFIG_KEYS) do c[k] = cfg[k] end
        return c
    end
    local function clearWindow(s, reason)
        if s.idleSince ~= nil then
            s.checkRestartReason = reason or "recheck"
            s.checkRestarts = (s.checkRestarts or 0) + 1
        end
        s.idleSince, s.minimum, s.maximum, s.decision = nil, nil, nil, nil
        s.menuCheck = nil
        s.ready, s.window, s.blocker = false, nil, reason
    end
    local function newCheck(s, reason)
        clearWindow(s, reason)
        s.qualified, s.requiresAcceptance = nil, s.uncertain == true
        s.epoch = (s.epoch or 0) + 1
    end
    local function limit(cfg)
        local floor = finite(cfg.idleCurrentFloor) and clamp(cfg.idleCurrentFloor, 0.3, 1.5) or 0.3
        return math.min(1.5, math.max(floor, 3 * cfg.capacityMah / 20000))
    end
    local function exceeded(cfg, current) return current > limit(cfg) + 0.000001 end
    local function reference(chemistry, mv)
        local curve = chemistry.curve
        if not curve then return nil end
        if mv <= curve[1] then return 0 end
        for i = 2, #curve do
            if mv <= curve[i] then
                return round((SOC[i - 1] + (mv - curve[i - 1]) * (SOC[i] - SOC[i - 1])
                    / (curve[i] - curve[i - 1])) * 100)
            end
        end
        return 10000
    end
    local function decide(cfg, minimum, maximum, used)
        local chemistry = TYPES[cfg.chemistry]
        local low = round(minimum / cfg.cellCount)
        local high = round(maximum / cfg.cellCount)
        local counter = round(clamp((cfg.capacityMah - used) / cfg.capacityMah, 0, 1) * 10000)
        local refLow, refHigh = reference(chemistry, low), reference(chemistry, high)
        local ref = refLow
        if refLow and math.abs(counter - refHigh) > math.abs(counter - refLow) then ref = refHigh end
        local delta = ref and counter - ref or nil
        local band = "manual"
        if high > round(chemistry.full * 1000) + 150 then band = "cells"
        elseif delta and math.abs(delta) > 2000 then band = "blocked"
        elseif delta and math.abs(delta) <= 1000 then band = "auto" end
        return {counterBP = counter, referenceBP = ref, referenceLowBP = refLow,
            referenceHighBP = refHigh, deltaBP = delta, band = band}
    end
    local function difference(d) return d.deltaBP and math.ceil(math.abs(d.deltaBP) / 10) / 10 or nil end
    local function sameDecision(a, b)
        return a and b and a.band == b.band and difference(a) == difference(b)
            and round(a.counterBP / 10) == round(b.counterBP / 10)
            and (a.referenceLowBP and round(a.referenceLowBP / 10))
                == (b.referenceLowBP and round(b.referenceLowBP / 10))
            and (a.referenceHighBP and round(a.referenceHighBP / 10))
                == (b.referenceHighBP and round(b.referenceHighBP / 10))
            and (a.deltaBP == nil or a.deltaBP >= 0) == (b.deltaBP == nil or b.deltaBP >= 0)
    end
    local function inputs(readings)
        readings = readings or {}
        if readings.live ~= true then return {live = false} end
        return {live = true, voltage = positive(readings.voltage), current = nonnegative(readings.current),
            consumed = nonnegative(readings.consumed), cellMin = positive(readings.cellMin),
            percent = finite(readings.percent) and readings.percent >= 0 and readings.percent <= 100 and readings.percent or nil,
            armOff = readings.armOff == true}
    end
    local function publish(s, cfg, r, now, status, reason, trusted)
        local remaining = trusted ~= nil and positive(cfg.capacityMah)
            and math.max(0, cfg.capacityMah - trusted) or nil
        local percent
        if cfg.batteryMethod == 1 then
            percent = remaining and clamp(remaining * 100 / cfg.capacityMah, 0, 100) or nil
        elseif cfg.batteryMethod == 2 then percent = r.percent
        elseif cfg.batteryMethod == 3 and r.voltage and validInteger(cfg.chemistry, 1, 4)
            and validInteger(cfg.cellCount, 1, 16) then
            local chem = TYPES[cfg.chemistry]
            percent = clamp((r.voltage / cfg.cellCount - chem.empty) * 100 / (chem.full - chem.empty), 0, 100)
        end
        if not r.live or status == "config" or status == "preview" or status == "clock" then
            percent, remaining = nil, nil
        end
        local d = s.decision
        local canAccept = false
        if r.live and cfg.batteryMethod == 1 and s.ready and not s.qualified and d then
            canAccept = r.armOff == true and d.band ~= "cells" and d.band ~= "blocked"
        elseif r.live and cfg.batteryMethod ~= 1 and s.uncertain then
            canAccept = r.armOff and r.consumed ~= nil
                and (not (cfg.voltageSource ~= nil or s.seenVoltage) or r.voltage ~= nil)
            if canAccept and r.voltage and validInteger(cfg.chemistry, 1, 4)
                and validInteger(cfg.cellCount, 1, 16) then
                canAccept = round(r.voltage * 1000 / cfg.cellCount) <= round(TYPES[cfg.chemistry].full * 1000) + 150
            end
        end
        local out = {percent = percent ~= nil and round(percent) or nil, remaining = remaining,
            consumed = r.consumed, voltage = r.voltage, current = r.current, cellMin = r.cellMin,
            valid = percent ~= nil, method = cfg.batteryMethod, status = status, reason = reason,
            canAccept = canAccept, counterReset = s.uncertain == true, estimated = cfg.batteryMethod == 3,
            difference = d and difference(d) or nil,
            counterPercent = d and d.counterBP / 100 or nil,
            counterAbove = d and d.deltaBP and d.deltaBP > 0,
            lowCellVoltage = r.voltage and validInteger(cfg.cellCount, 1, 16)
                and TYPES[cfg.chemistry] and r.voltage / cfg.cellCount < TYPES[cfg.chemistry].empty,
            referenceLow = d and d.referenceLowBP and d.referenceLowBP / 100 or nil,
            referenceHigh = d and d.referenceHighBP and d.referenceHighBP / 100 or nil,
            checkRemaining = s.idleSince and math.max(0, math.ceil(10 - (now - s.idleSince))) or 10,
            checkRestartReason = s.checkRestartReason, checkRestarts = s.checkRestarts or 0,
            currentLimit = positive(cfg.capacityMah) and limit(cfg) or nil}
        if canAccept then
            out.ticket = {epoch = s.epoch, window = s.window, config = s.config,
                decision = d, uncertain = s.uncertain == true}
        end
        s.result = out
        return out
    end

    function M.new() return {epoch = 0} end
    function M.status(s) return s and s.result or nil end

    -- ETHOS can suspend widget wakeups in its menu. Only an already completed,
    -- actionable check may cross that explicit UI transition, for at most 60 s.
    -- This does not qualify a pack or authorize acceptance. Resume resamples all
    -- battery inputs, and the confirmation retains its ordinary freshness guard.
    function M.holdForMenu(s, cfg, now)
        if not s or not finite(now) or not sameConfig(s.config, cfg or {}) then return end
        if s.menuCheck and now >= s.menuCheck.opened and now <= s.menuCheck.expires then return end
        s.menuCheck = nil
        if cfg.batteryMethod ~= 1 or not s.ready or s.qualified or not s.result
            or not s.result.canAccept or not s.lastClock or now < s.lastClock or now - s.lastClock > 1 then return end
        s.menuCheck = {epoch = s.epoch, window = s.window, config = s.config, opened = now, expires = now + 60}
    end

    function M.resumeFromMenu(s, cfg, readings, now)
        local result = M.update(s, cfg, readings, now)
        s.menuCheck = nil
        return result
    end

    -- The user also needs time to read the confirmation dialog. Bind that
    -- bounded review to its exact ticket; unrelated/older dialogs cannot use it.
    function M.holdForConfirmation(s, cfg, now, ticket)
        if not ticket or ticket.epoch ~= s.epoch or ticket.window ~= s.window
            or ticket.config ~= s.config or ticket.uncertain ~= (s.uncertain == true) then return end
        M.holdForMenu(s, cfg, now)
        if s.menuCheck then s.menuCheck.confirmation = ticket end
    end

    function M.cancelConfirmation(s, ticket)
        if s.menuCheck and s.menuCheck.confirmation == ticket then s.menuCheck = nil end
    end

    function M.update(s, cfg, readings, now)
        cfg = cfg or {}
        local r = inputs(readings)
        if not finite(now) then return publish(s, cfg, {live = false}, 0, "clock", "clock", nil) end
        if cfg.preview then return publish(s, cfg, {live = false}, now, "preview", "preview", nil) end
        local delay = finite(cfg.endDelay) and clamp(cfg.endDelay, 3, 120) or 10
        local menu = s.menuCheck
        local held = menu and finite(now) and now >= menu.opened and now <= menu.expires
            and menu.epoch == s.epoch and menu.window == s.window and menu.config == s.config
            and sameConfig(s.config, cfg) and s.ready and not s.qualified
        if held and (not r.live or not r.armOff or not r.voltage or r.current == nil
            or exceeded(cfg, r.current) or r.consumed == nil
            or not sameDecision(s.decision, decide(cfg, math.min(s.minimum, round(r.voltage * 1000)),
                math.max(s.maximum, round(r.voltage * 1000)), r.consumed))) then
            clearWindow(s, "readings-changed")
            held = false
        end
        if not sameConfig(s.config, cfg) then
            s.config = copyConfig(cfg)
            s.high, s.uncertain, s.lossSince, s.newPack, s.seenVoltage, s.lastClock = nil, nil, nil, nil, nil, nil
            newCheck(s, "setup-changed")
        elseif not held and s.lastClock and (now < s.lastClock or now - s.lastClock >= delay) then
            newCheck(s, now < s.lastClock and "clock-backwards" or "sampling-gap")
        end
        if not held and s.lastClock and now - s.lastClock > 1 then clearWindow(s, "sampling-gap") end
        s.lastClock = now
        if r.voltage then s.seenVoltage = true end
        local voltageExpected = cfg.batteryMethod ~= 2 or cfg.voltageSource ~= nil
            or cfg.voltageConfigured == true or s.seenVoltage
        if voltageExpected and r.voltage == nil then
            if not s.lossSince or now < s.lossSince then s.lossSince = now end
            if now - s.lossSince >= delay then s.newPack, s.qualified = true, nil end
        elseif r.voltage then
            if s.lossSince and now - s.lossSince >= delay then s.newPack = true end
            if s.newPack then
                s.high, s.uncertain, s.newPack = nil, nil, nil
                newCheck(s, "pack-reconnected")
            end
            s.lossSince = nil
        end
        local capacityOK = finite(cfg.capacityMah) and cfg.capacityMah >= 100 and cfg.capacityMah <= 100000
        local trusted
        if r.consumed and capacityOK then
            local tolerance = math.max(1, cfg.capacityMah * 0.001)
            if s.high and r.consumed + tolerance < s.high then s.uncertain = true end
            s.high = math.max(s.high or r.consumed, r.consumed)
            if not s.uncertain then trusted = r.consumed end
        end
        if not validInteger(cfg.batteryMethod, 1, 3) then
            clearWindow(s, "method")
            return publish(s, cfg, r, now, "config", "method", nil)
        end
        if cfg.batteryMethod ~= 1 then
            clearWindow(s)
            if cfg.batteryMethod == 3 and (not validInteger(cfg.chemistry, 1, 4)
                or not validInteger(cfg.cellCount, 1, 16)) then
                return publish(s, cfg, r, now, "config", "configuration", nil)
            end
            local present = cfg.batteryMethod == 2 and r.percent ~= nil or cfg.batteryMethod == 3 and r.voltage ~= nil
            local status = not r.live and "telemetry-lost" or not present and "missing"
                or cfg.batteryMethod == 2 and "percent" or "estimate"
            return publish(s, cfg, r, now, status, s.uncertain and "counter-reset" or nil, trusted)
        end
        if not capacityOK or not validInteger(cfg.chemistry, 1, 4) or not validInteger(cfg.cellCount, 1, 16) then
            clearWindow(s, "configuration")
            return publish(s, cfg, r, now, "config", "configuration", nil)
        end
        if not r.voltage then
            clearWindow(s, "voltage")
            return publish(s, cfg, r, now, not r.live and "telemetry-lost" or "missing", "voltage", nil)
        end
        if s.uncertain and not s.requiresAcceptance then
            s.qualified, s.requiresAcceptance = nil, true
            clearWindow(s, "counter-reset")
        end
        if r.consumed == nil then
            clearWindow(s, "consumption")
            return publish(s, cfg, r, now, "missing", "consumption", nil)
        end
        if s.qualified then return publish(s, cfg, r, now, "accepted", nil, trusted) end
        if r.current == nil or exceeded(cfg, r.current) then
            local reason = r.current and "load" or "current"
            clearWindow(s, reason)
            return publish(s, cfg, r, now, "checking", reason, nil)
        end
        local mv = round(r.voltage * 1000)
        local span = math.max(s.maximum or mv, mv) - math.min(s.minimum or mv, mv)
        if not s.idleSince or span > 200 then
            clearWindow(s, span > 200 and "unstable" or nil)
            s.idleSince, s.minimum, s.maximum, s.window = now, mv, mv, {}
        else s.minimum, s.maximum = math.min(s.minimum, mv), math.max(s.maximum, mv) end
        if now - s.idleSince < 10 then return publish(s, cfg, r, now, "checking", s.blocker or "settling", nil) end
        s.ready, s.decision = true, decide(cfg, s.minimum, s.maximum, r.consumed)
        if s.decision.band == "auto" and not s.requiresAcceptance then
            s.qualified = true
            return publish(s, cfg, r, now, "accepted", nil, trusted)
        end
        local status = s.decision.band == "auto" and "manual" or s.decision.band
        local reason = s.requiresAcceptance and "counter-reset" or s.decision.referenceBP == nil and "profile" or "counter"
        return publish(s, cfg, r, now, status, reason, nil)
    end

    -- Capture update().ticket when opening a confirmation dialog. Passing it back
    -- prevents an old dialog from accepting another setup, window or pack episode.
    function M.accept(s, cfg, readings, now, ticket)
        cfg = cfg or {}
        local r = inputs(readings)
        local function reject(reason, reset)
            if reset then clearWindow(s, reason) end
            return false, reason, M.update(s, cfg, readings, now)
        end
        if cfg.preview then return reject("preview") end
        if not finite(now) or not sameConfig(s.config, cfg) then return reject("setup-changed") end
        if ticket and (ticket.epoch ~= s.epoch or ticket.window ~= s.window
            or ticket.config ~= s.config or ticket.uncertain ~= (s.uncertain == true)) then return reject("stale-confirmation") end
        if not r.live then clearWindow(s, "telemetry-lost"); return false, "telemetry-lost", M.update(s, cfg, readings, now) end
        if not r.armOff then return reject("arm-not-off") end
        if cfg.batteryMethod ~= 1 then
            if not s.uncertain then return reject("no-reset") end
            if r.consumed == nil or (cfg.voltageSource ~= nil or s.seenVoltage) and not r.voltage then return reject("missing") end
            if r.voltage and validInteger(cfg.chemistry, 1, 4) and validInteger(cfg.cellCount, 1, 16)
                and round(r.voltage * 1000 / cfg.cellCount) > round(TYPES[cfg.chemistry].full * 1000) + 150 then return reject("cells") end
            s.high, s.uncertain, s.lossSince, s.newPack = r.consumed, nil, nil, nil
            return true, nil, M.update(s, cfg, readings, now)
        end
        if not positive(cfg.capacityMah) or not validInteger(cfg.chemistry, 1, 4)
            or not validInteger(cfg.cellCount, 1, 16) then return reject("configuration") end
        if not r.voltage or r.consumed == nil or r.current == nil then return reject("missing", true) end
        if exceeded(cfg, r.current) then return reject("load", true) end
        local mv = round(r.voltage * 1000)
        local minimum, maximum = math.min(s.minimum or mv, mv), math.max(s.maximum or mv, mv)
        local d = decide(cfg, minimum, maximum, r.consumed)
        if d.band == "cells" or d.band == "blocked" then return reject(d.band) end
        if s.qualified then return reject("already-accepted") end
        if not s.ready or not s.lastClock or now < s.lastClock or now - s.lastClock > 1
            or maximum - minimum > 200 then return reject("check-expired", true) end
        if not sameDecision(s.decision, d) or ticket and not sameDecision(ticket.decision, d) then
            return reject("readings-changed", true)
        end
        s.high, s.uncertain, s.lossSince, s.newPack = r.consumed, nil, nil, nil
        s.qualified, s.requiresAcceptance = true, nil
        return true, nil, M.update(s, cfg, readings, now)
    end
    function M.confirm(s, cfg, readings, now, ticket)
        local review = s.menuCheck
        if review and review.confirmation == ticket then
            if not finite(now) or now < review.opened or now > review.expires then
                clearWindow(s, "check-expired")
                return false, "check-expired", M.update(s, cfg, readings, now)
            end
            -- Fresh inputs must still match the completed check. Update can
            -- invalidate its window/ticket on loss, load or changed readings.
            M.resumeFromMenu(s, cfg, readings, now)
        end
        return M.accept(s, cfg, readings, now, ticket)
    end
    return M
end)()
-- Inlined by the SoarDeck builder. Flight details are kept in RAM.
local SoarFlightLog = (function()
    local M, session = {}, nil
    local MAX_POINTS = 48

    local function checksum(bytes)
        local hash = 5381
        for i = 1, #bytes do hash = (hash * 33.0 + bytes:byte(i)) % 2147483647 end
        return math.floor(hash)
    end

    local function readSlot(path)
        local file = Soar.call(io.open, path, "rb")
        if not file then return nil end
        local bytes = Soar.call(io.read, file, 2048)
        Soar.call(io.close, file)
        return type(bytes) == "string" and bytes or ""
    end

    local function loadSlot(s, suffix)
        local bytes = readSlot(s.path .. suffix)
        if not bytes then return end
        local body, identity, sequence, count, check = bytes:match("^(SD1|(%x+)|(%d+)|(%d+)|)(%d+)\n$")
        if not body or tonumber(check) ~= checksum(body) then
            s.damaged = true
            return
        end
        if identity ~= s.identity then
            s.blocked = true
            return
        end
        sequence, count = tonumber(sequence), tonumber(count)
        if sequence > 1000000000 or count > 999999 or sequence < 1
            or (sequence % 2 == 1 and "a.dat" or "b.dat") ~= suffix then
            s.damaged = true
        elseif sequence > s.sequence then
            s.sequence, s.count = sequence, count
        end
    end

    local function saveCounter(s, count)
        if s.blocked then return false end
        local sequence = s.sequence + 1
        local body = "SD1|" .. s.identity .. "|" .. sequence .. "|" .. count .. "|"
        local bytes = body .. checksum(body) .. "\n"
        local path = s.path .. (sequence % 2 == 1 and "a.dat" or "b.dat")
        local file = Soar.call(io.open, path, "w")
        if file then
            local wrote = pcall(io.write, file, bytes)
            local closed = pcall(io.close, file)
            if wrote and closed and readSlot(path) == bytes then
                s.sequence, s.error, s.attempts = sequence, nil, nil
                return true
            end
        end
        s.error = "Counter save failed"
        return false
    end

    function M.get(w)
        if not session or session.key ~= w.modelKey then
            local key = w.modelKey
            local s = {key=key, count=0, sequence=0}
            if #key > 512 or key == "" then
                s.blocked, s.error = true, "Counter unavailable for this model"
            else
                s.identity = key:gsub(".", function(c) return string.format("%02x", c:byte()) end)
                s.path = "/scripts/sd" .. string.format("%08x", checksum(key))
                loadSlot(s, "a.dat")
                loadSlot(s, "b.dat")
                s.blocked = s.blocked or (s.damaged and s.sequence == 0)
                if s.blocked then s.error = "Counter file invalid" end
            end
            session = s
        end
        return session
    end

    local function extreme(flight, key, value, choose)
        if value ~= nil then flight[key] = choose(flight[key] or value, value) end
    end

    local function sampleTrace(flight, data)
        local points = flight.points
        if #points >= MAX_POINTS then
            for i = 2, MAX_POINTS / 2 do points[i] = points[2 * i - 1] end
            for i = MAX_POINTS / 2 + 1, MAX_POINTS do points[i] = nil end
            flight.interval = flight.interval * 2
        end
        points[#points+1] = {time=flight.elapsed, altitude=data.altitude, vario=data.vario,
            altitudeSegment=flight.altitudeSegment, varioSegment=flight.varioSegment}
        flight.nextPoint = flight.elapsed + flight.interval
    end

    local function finish(s, w, now)
        if s.flight and s.flight.counted then
            s.last = s.flight
            if w.cfg.autoLogEnabled then w.logDue = now + w.cfg.autoLogDelay end
        end
        s.flight = nil
    end

    function M.update(w, data, active, now, dt)
        local s = M.get(w)
        if s.owner and s.owner ~= w and now >= s.ownerAt and now-s.ownerAt <= 2
            and (s.flight or not active) then return end
        if s.owner ~= w then dt = 0 end
        if s.ownerAt and now < s.ownerAt and s.attempts then s.retryAt = now end
        s.owner, s.ownerAt = w, now
        if data.flightKnown and not active then
            finish(s, w, now)
        elseif active and not s.flight then
            s.flight = {elapsed=0, duration=0, motorTime=0, points={}, interval=1, nextPoint=0,
                altitudeSegment=0, varioSegment=0, minimum=w.cfg.flightMinimum, modelType=w.cfg.modelType}
            w.logDue = nil
            dt = 0
        end
        local f = s.flight
        if f then
            local running = active and data.live
            local elapsed = running and f.running and dt or 0
            f.elapsed = f.elapsed + dt
            f.duration = f.duration + elapsed
            if elapsed > 0 and f.motorOn and data.motorActive then f.motorTime = f.motorTime + elapsed end
            local gliding=running and data.motorKnown and not data.motorActive and data.altitude~=nil and data.vario~=nil
            f.glide=gliding and f.wasGliding and dt>0 and dt<=w.cfg.freshSeconds and (f.glide+dt) or 0
            f.bestGlide=math.max(f.bestGlide or 0,f.glide)
            f.wasGliding=gliding
            f.running, f.motorOn = running, running and data.motorActive
            if not running or dt == 0 or data.altitude == nil then f.altitudeSegment = f.altitudeSegment + 1 end
            if not running or dt == 0 or data.vario == nil then f.varioSegment = f.varioSegment + 1 end
            if running then
                extreme(f, "maxAltitude", data.altitude, math.max)
                extreme(f, "maxClimb", data.vario, math.max)
                extreme(f, "maxSink", data.vario, math.min)
                extreme(f, "maxAir", data.airspeed, math.max)
                extreme(f, "maxGround", data.groundspeed, math.max)
                extreme(f, "minRx", data.rxVoltage, math.min)
                if data.rf ~= nil then
                    if f.rfUnit ~= data.rfUnit then f.minRF = nil end
                    f.rfUnit = data.rfUnit
                    extreme(f, "minRF", data.rf, math.min)
                end
                if f.modelType == 2 then
                    extreme(f, "minPack", data.battery.voltage, math.min)
                    extreme(f, "maxCurrent", data.battery.current, math.max)
                    local used = data.battery.consumed
                    if not f.consumptionStarted then
                        f.consumptionStarted, f.startConsumed = true, used
                    elseif elapsed==0 or not used or not f.lastConsumed or used<f.lastConsumed then
                        f.startConsumed = nil
                    end
                    f.consumed = f.startConsumed and used - f.startConsumed or nil
                    f.lastConsumed = used
                end
                if f.elapsed >= f.nextPoint then sampleTrace(f, data) end
            else
                f.startConsumed, f.lastConsumed, f.consumed = nil, nil, nil
            end
            if not f.counted and f.duration >= f.minimum then
                f.counted = true
                s.count = math.min(999999, s.count + 1)
                s.attempts, s.retryAt = 0, now
            end
        end
        if s.attempts and s.attempts < 3 and now >= s.retryAt then
            local attempts = s.attempts + 1
            if not saveCounter(s, s.count) then s.attempts, s.retryAt = attempts, now + 5 end
        end
    end

    -- The loader calls this after the last SoarDeck widget is destroyed, normally at
    -- a model switch. The count is on the SD card; flight details and the last flight
    -- exist only in RAM and are dropped. An unsaved count is saved first. Returns
    -- false, so the file stays loaded, only while that count still cannot be saved.
    function M.release()
        local s = session
        if s and s.attempts ~= nil then saveCounter(s, s.count) end
        if s and s.attempts ~= nil then return false end
        session = nil
        return true
    end

    function M.suspend(w, discard)
        if session and session.owner == w then
            session.owner = nil
            if discard then session.flight = nil end
        end
        w.logDue = nil
    end

    function M.reset(w)
        local s = M.get(w)
        if s.flight then return false, "End the flight before resetting the counter." end
        if not saveCounter(s, 0) then return false, s.error end
        s.count, s.last = 0, nil
        return true
    end
    return M
end)()
-- SPDX-License-Identifier: MIT
-- Native LCD presentation. Source sampling, history, audio and battery decisions
-- belong to the controller; paint never reads a telemetry source or opens a file.
local SoarRender = (function()
    local M = {}
    -- Framework destroy need not be followed by paint/prepare. Release every
    -- renderer-owned root immediately, even when an old form keeps widget alive.
    -- No native API, allocation, or source access is needed for this bounded hook.
    function M.destroy(widget)
        if type(widget)~="table"then return end
        widget._soarRenderPlans,widget._soarTextCache,widget._soarRenderContext=nil,nil,nil
        widget._soarGraphCache,widget._soarGraphInput,widget._soarGraphProjections=nil,nil,nil
        widget._soarDialGeometry,widget._soarDialKey,widget._soarPrepareContext=nil,nil,nil
        widget._soarRenderWidth,widget._soarRenderHeight=nil,nil
        widget._soarRenderFrame=nil
    end
    local pi, sin, cos, floor = math.pi, math.sin, math.cos, math.floor
    local huge, negativeHuge = math.huge, -math.huge
    local palettes = {}
    local recordPrimitive,recordText,recordCircle,recordImage,recordGraph,paintGraph,settleTextFits
    local NATIVE_NAMES={"getWindowSize","RGB","color","font","getTextSize","drawFilledRectangle","drawLine","drawCircle","drawFilledCircle","drawBitmap","drawText"}
    local function resolveNative()
        local functions={}
        for i=1,#NATIVE_NAMES do local name=NATIVE_NAMES[i];local fn=lcd and lcd[name];functions[name]=type(fn)=="function" and fn or false end
        return functions
    end
    local EMPTY_HISTORY = {}
    local function finite(v)
        return type(v) == "number" and v > negativeHuge and v < huge
    end
    local function clamp(v, low, high)
        if v < low then return low end
        if v > high then return high end
        return v
    end
    local function round(v) return floor(v + 0.5) end
    local function native(name, ...)
        local fn=lcd and lcd[name]
        if type(fn)=="function" then return pcall(fn,...) end
        return false
    end
    local function rgb(r, g, b)
        local ok, value = native("RGB", r, g, b)
        return ok and value or r * 65536 + g * 256 + b
    end
    local function palette(light,deck)
        local key = light and 1 or deck and 3 or 2
        if palettes[key] then return palettes[key] end
        local p = {
            bg = light and rgb(246, 244, 236) or rgb(0, 0, 0),
            fg = light and rgb(19, 30, 26) or rgb(244, 247, 251),
            muted = light and rgb(84, 99, 91) or rgb(145, 160, 175),
            line = light and rgb(190, 199, 185) or rgb(69, 86, 96),
            grid = light and rgb(220, 224, 212) or rgb(25, 38, 42),
            track = light and rgb(219, 225, 213) or rgb(25, 37, 40),
            climb = light and rgb(16, 99, 58) or rgb(78, 218, 191),
            green = light and rgb(21, 117, 66) or rgb(53, 220, 139),
            yellow = light and rgb(145, 105, 0) or rgb(255, 211, 63),
            orange = light and rgb(167, 88, 13) or rgb(255, 151, 48),
            red = light and rgb(186, 38, 52) or rgb(255, 73, 91),
            motor = light and rgb(239, 225, 185) or rgb(54, 44, 22),
        }
        if key==3 then
            p.bg,p.fg,p.muted=rgb(8,15,22),rgb(242,247,255),rgb(176,194,210)
            p.line,p.track,p.climb,p.green=rgb(48,65,81),rgb(32,50,63),rgb(71,220,203),rgb(66,228,161)
        end
        palettes[key] = p
        return p
    end
    local function fonts(small)
        local result, seen = {}, {}
        local function add(value)
            if value ~= nil and not seen[value] then
                seen[value] = true
                result[#result + 1] = value
            end
        end
        if not small then
            add(FONT_XXL); add(FONT_XL); add(FONT_L_BOLD); add(FONT_L)
            add(FONT_M_BOLD or FONT_STD_BOLD); add(FONT_M or FONT_STD)
        end
        add(FONT_S); add(FONT_XS)
        if #result == 0 then add(FONT_STD or FONT_M or 0) end
        return result
    end
    local fontSet
    local function fontLists()
        local a, b, c, d = FONT_XXL, FONT_XL, FONT_L_BOLD, FONT_L
        local e, f, g, h = FONT_M_BOLD or FONT_STD_BOLD, FONT_M or FONT_STD, FONT_S, FONT_XS
        if not fontSet or fontSet.a ~= a or fontSet.b ~= b or fontSet.c ~= c or fontSet.d ~= d
            or fontSet.e ~= e or fontSet.f ~= f or fontSet.g ~= g or fontSet.h ~= h then
            fontSet = {a=a,b=b,c=c,d=d,e=e,f=f,g=g,h=h,large=fonts(false),small=fonts(true)}
        end
        return fontSet.large, fontSet.small
    end
    local function prefix(value, bytes)
        bytes = math.min(bytes, #value)
        local nextByte = value:byte(bytes + 1)
        while bytes > 0 and nextByte and nextByte >= 128 and nextByte < 192 do
            bytes = bytes - 1
            nextByte = value:byte(bytes + 1)
        end
        return value:sub(1, bytes)
    end
    local function clean(value)
        value = tostring(value or ""):gsub("[%c]", " ")
        return #value > 120 and prefix(value, 120) or value
    end
    local function number(value, decimals, signed)
        if not finite(value) then return "--" end
        if math.abs(value) < 0.5 * 10 ^ -(decimals or 0) then value = 0 end
        return string.format((signed and "%+." or "%.") .. tostring(decimals or 0) .. "f", value)
    end
    local function timer(value)
        if not finite(value) then return "--:--" end
        value = math.max(0, math.floor(value))
        local minutes = math.floor(value / 60)
        if minutes > 99 then return string.format("%dh%02d", math.floor(minutes / 60), minutes % 60) end
        return string.format("%02d:%02d", minutes, value % 60)
    end
    local Context = {}
    Context.__index = Context
    local function context(widget, width, height)
        local cfg = type(widget.cfg) == "table" and widget.cfg or {}
        local data = type(widget.data) == "table" and widget.data or {}
        local cache = widget._soarTextCache
        if type(cache) ~= "table" or type(cache.entries) ~= "table" then
            cache = {entries = {}, keys = {}, cursor = 0, heights = {}, starts = {{}, {}}}
            widget._soarTextCache = cache
        end
        if not cache.heights then cache.heights = {} end
        if not cache.starts or cache.startsHeight ~= height then
            cache.starts, cache.startsHeight = {{}, {}}, height
        end
        local c = widget._soarRenderContext
        if not c then c = setmetatable({}, Context); widget._soarRenderContext = c end
        c.widget, c.cfg, c.data, c.width, c.height = widget, cfg, data, width, height
        c.sx, c.sy, c.small, c.imperial = width / 800, height / 480, width < 600, cfg.unitMode == 2
        c.p, c.cache = palette(cfg.style == 4 or cfg.daylight == true,cfg.style==1), cache
        c.fontList, c.smallFonts = fontLists()
        c.lastColor, c.lastFont, c.prepareOnly, c.recordPlan = nil, nil, false, nil
        c.api=resolveNative()
        c.altFactor, c.varioFactor, c.speedFactor = c.imperial and 3.28084 or 1,
            c.imperial and 196.8504 or 1, c.imperial and 0.621371 or 1
        c.altUnit, c.varioUnit, c.speedUnit = c.imperial and "ft" or "m",
            c.imperial and "ft/min" or "m/s", c.imperial and "mph" or "km/h"
        return c
    end
    function Context:color(value)
        if self.recordPlan then self.lastColor=value;return end
        if self.lastColor ~= value then if self.api.color then self.api.color(value) end; self.lastColor = value end
    end
    function Context:font(value)
        if self.lastFont ~= value then if self.api.font then self.api.font(value) end; self.lastFont = value end
    end
    function Context:measure(value)
        local ok,w,h
        if self.api.getTextSize then ok,w,h=pcall(self.api.getTextSize,value) end
        if ok and type(w)=="number" and type(h)=="number" and w>=0 and w<huge and h>0 and h<huge then
            if self.lastFont ~= nil then self.cache.heights[self.lastFont] = h end
            return w, h
        end
        return #value * 7, 14
    end
    function Context:rect(x, y, w, h, color)
        local x1, y1 = floor(x * self.sx + 0.5), floor(y * self.sy + 0.5)
        local x2, y2 = floor((x + w) * self.sx + 0.5), floor((y + h) * self.sy + 0.5)
        if x1 < 0 then x1 = 0 elseif x1 > self.width then x1 = self.width end
        if x2 < 0 then x2 = 0 elseif x2 > self.width then x2 = self.width end
        if y1 < 0 then y1 = 0 elseif y1 > self.height then y1 = self.height end
        if y2 < 0 then y2 = 0 elseif y2 > self.height then y2 = self.height end
        if x2 > x1 and y2 > y1 then
            if self.recordPlan then recordPrimitive(self,1,color,x1,y1,x2-x1,y2-y1)
            else self:color(color);if self.api.drawFilledRectangle then self.api.drawFilledRectangle(x1,y1,x2-x1,y2-y1) end end
        end
    end
    function Context:line(x1, y1, x2, y2, color)
        self:color(color)
        local edgeX, edgeY = self.width - 1, self.height - 1
        x1, y1 = floor(x1 * self.sx + 0.5), floor(y1 * self.sy + 0.5)
        x2, y2 = floor(x2 * self.sx + 0.5), floor(y2 * self.sy + 0.5)
        if x1 < 0 then x1 = 0 elseif x1 > edgeX then x1 = edgeX end
        if x2 < 0 then x2 = 0 elseif x2 > edgeX then x2 = edgeX end
        if y1 < 0 then y1 = 0 elseif y1 > edgeY then y1 = edgeY end
        if y2 < 0 then y2 = 0 elseif y2 > edgeY then y2 = edgeY end
        if self.recordPlan then recordPrimitive(self,2,color,x1,y1,x2,y2)
        elseif self.api.drawLine then self.api.drawLine(x1,y1,x2,y2) end
    end
    function Context:circle(x, y, radius, color, filled)
        if self.recordPlan then recordCircle(self,x,y,radius,color,filled);return end
        self:color(color)
        local px, py, r = round(x * self.sx), round(y * self.sy), math.max(1, round(radius * math.min(self.sx, self.sy)))
        if px - r >= 0 and py - r >= 0 and px + r < self.width and py + r < self.height then
            local fn=self.api[filled and "drawFilledCircle" or "drawCircle"]
            local ok=fn and pcall(fn,px,py,r)
            if ok then return end
        end
        -- A polygon outline is also supported by the smallest LCD test/API surface.
        local rx, ry = r / self.sx, r / self.sy
        local oldX, oldY = x + rx, y
        for i = 1, 36 do
            local angle = i * pi / 18
            local nextX, nextY = x + cos(angle) * rx, y + sin(angle) * ry
            self:line(oldX, oldY, nextX, nextY, color)
            oldX, oldY = nextX, nextY
        end
    end
    function Context:text(x, y, value, w, h, color, align, small, spec)
        if self.recordPlan then return recordText(self,x,y,value,w,h,color,align,small,spec) end
        if spec and spec[10]~=nil and spec[14]==self.fontList then
            self:font(spec[10]);self:color(color or self.p.fg)
            if self.api.drawText then self.api.drawText(spec[11],spec[12],spec[13],LEFT or 0) end
            return spec[15],spec[16]
        end
        local api,cache=self.api,self.cache
        local pw,ph
        if spec then value,pw,ph=spec[1],spec[2],spec[3]
        else value=clean(value);pw,ph=math.max(0,math.floor(w*self.sx)),math.max(0,math.floor(h*self.sy)) end
        if pw < 3 or ph < 1 or value == "" then return 0, 0 end
        local key = spec and spec[4] or pw .. "|" .. ph .. "|" .. (small and 1 or 0) .. "|" .. value
        local fitted = cache.entries[key]
        if fitted and fitted[1]~=nil then
            -- Prepared text can lend its flat measured payload to the SAME
            -- bounded cache. General fallback preserves the original format.
            fitted={font=fitted[10],value=fitted[13],w=fitted[17],h=fitted[18]}
            cache.entries[key]=fitted
        end
        if not fitted then
            local candidates = small and self.smallFonts or self.fontList
            local chosen, tw, th
            local starts = cache.starts[small and 2 or 1]
            local index, last = starts[ph] or 1, #candidates
            -- The leading fonts rejected on height for this box remain
            -- rejected for every label of that same height. Cache only the
            -- leading index; each string still has its width checked.
            while index < last and cache.heights[candidates[index]]
                and cache.heights[candidates[index]] > ph do index = index + 1 end
            starts[ph] = index
            while index <= last do
                local font = candidates[index]
                -- A system font has a fixed line height. Once measured in
                -- this widget, do not reselect/measure an oversized font for
                -- every small label in a cold frame. The final fallback is
                -- still measured, and width/actual height are always checked.
                local knownHeight = cache.heights[font]
                if not knownHeight or knownHeight <= ph or index == last then
                    if self.lastFont~=font then if api.font then api.font(font)end;self.lastFont=font end
                    local ok
                    if api.getTextSize then ok,tw,th=pcall(api.getTextSize,value)end
                    if ok and type(tw)=="number" and type(th)=="number" and tw>=0 and tw<huge and th>0 and th<huge then
                        cache.heights[font]=th
                    else tw,th=#value*7,14 end
                    chosen = font
                    if tw <= pw and th <= ph then break end
                end
                index = index + 1
            end
            if tw > pw then
                local suffix = "..."
                local suffixWidth = self:measure(suffix)
                if suffixWidth > pw then value = ""
                else
                    local low, high, best = 0, #value, ""
                    while low <= high do
                        local middle = math.floor((low + high) / 2)
                        local test = prefix(value, middle) .. suffix
                        if self:measure(test) <= pw then best = test; low = middle + 1
                        else high = middle - 1 end
                    end
                    value = best
                end
                tw, th = self:measure(value)
            end
            fitted = {font = chosen, value = value, w = tw, h = th}
            cache.cursor = cache.cursor % 128 + 1
            local old = cache.keys[cache.cursor]
            if old then cache.entries[old] = nil end
            cache.keys[cache.cursor] = key
            cache.entries[key] = fitted
        end
        if fitted.value == "" or fitted.h > self.height then return 0, 0 end
        local px = spec and spec[5] or x * self.sx
        if align == "right" then px = px + pw - fitted.w
        elseif align == "center" then px = px + (pw - fitted.w) / 2 end
        px = clamp(round(px), 0, math.max(0, self.width - fitted.w))
        local py = clamp(round(spec and spec[6] or y * self.sy), 0, math.max(0, self.height - fitted.h))
        if self.lastFont~=fitted.font then if api.font then api.font(fitted.font)end;self.lastFont=fitted.font end
        local tone=color or self.p.fg
        if self.lastColor~=tone then if api.color then api.color(tone)end;self.lastColor=tone end
        if self.api.drawText then self.api.drawText(px,py,fitted.value,LEFT or 0) end
        if spec then
            spec[10],spec[11],spec[12],spec[13],spec[15],spec[16]=fitted.font,px,py,fitted.value,fitted.w/self.sx,fitted.h/self.sy
            spec[14]=self.fontList
        end
        return fitted.w / self.sx, fitted.h / self.sy
    end
    local function converted(value, factor) return finite(value) and value * factor or nil end
    local function signColor(c, value)
        if not finite(value) then return c.p.muted end
        return value < 0 and c.p.yellow or c.p.climb
    end
    local function stat(c, x, y, w, title, value, unit, color, signed)
        c:text(x, y, title, w, 17, c.p.muted, nil, true)
        local decimals = unit == c.varioUnit and not c.imperial and 1 or 0
        c:text(x, y + 23, number(value, decimals, signed) .. (unit and " " .. unit or ""), w, 37, color or c.p.fg)
    end
    local function altitudeLabel(c)
        if c.data.altitudeLabel == "ALT SENSOR" then return "ALT SENSOR" end
        if c.data.altitudeLabel == "ALT REL" then return "ALT REL" end
        return c.cfg.altitudeMode == 2 and "ALT SENSOR" or "ALT REL"
    end
    local function altitude(c, x, y, w, h, centered)
        c:text(x, y, altitudeLabel(c), w, 19, c.p.muted, centered and "center" or nil, true)
        c:text(x, y + 27, number(converted(c.data.altitude, c.altFactor), 0) .. " " .. c.altUnit,
            w, h - 28, c.p.fg, centered and "center" or nil)
    end
    local function varioLabel(c) return c.data.derived and "VARIO (DERIVED)" or "VARIO (BARO)" end
    local function digitalVario(c, x, y, w, h, centered)
        c:text(x, y, varioLabel(c), w, 19, c.p.muted, centered and "center" or nil, true)
        local value = converted(c.data.vario, c.varioFactor)
        local unitHeight = c.imperial and 22 or 25
        c:text(x, y + 27, number(value, c.imperial and 0 or 1, true), w, h - 28 - unitHeight,
            signColor(c, c.data.vario), centered and "center" or nil)
        c:text(x, y + h - unitHeight, c.varioUnit, w, unitHeight, c.p.muted, centered and "center" or nil, true)
    end
    local function varioScale(c)
        local value = c.cfg.varioScale
        return finite(value) and clamp(value, 0.5, 20) or 5
    end
    local function verticalVario(c, x, y, w, h)
        local scale, value = varioScale(c), c.data.vario
        local bx, bw, steps = x + w * 0.33, w * 0.31, 20
        local gap, row = 2, (h - 2) / steps
        for index = 0, steps - 1 do
            local position = 1 - (index + 0.5) * 2 / steps
            local active = finite(value) and ((value >= 0 and position > 0 and position <= value / scale)
                or (value < 0 and position < 0 and position >= value / scale))
            c:rect(bx, y + index * row, bw, math.max(1, row - gap), active and signColor(c, value) or c.p.track)
        end
        c:line(bx - 5, y + h / 2, bx + bw + 5, y + h / 2, c.p.line)
        for index = -2, 2 do
            local displayed = index * scale / 2 * c.varioFactor
            c:text(x + w * 0.68, y + h / 2 - index * h / 4 - 8, w > 55 and number(displayed, c.imperial and 0 or 1, index ~= 0) or number(displayed, 0, index ~= 0),
                w * 0.7, 17, c.p.muted, nil, true)
        end
    end
    local function header(c, motor)
        if c.cfg.style==1 then return end
        local d = c.data
        c:text(24, 9, "MODEL", 282, 17, c.p.muted, nil, true)
        c:text(24, 31, d.modelName or c.cfg.modelName or "SoarDeck", 292, 38, c.p.fg)
        local subtitle = motor and "MOTOR GLIDER" or "SAILPLANE"
        if d.preview then subtitle = subtitle .. " / PREVIEW"
        elseif d.live == false then subtitle = subtitle .. " / NO DATA" end
        c:text(24, 78, subtitle, 300, 17, d.live == false and not d.preview and c.p.red or c.p.muted, nil, true)
        c:text(350, 12, "RF", 112, 16, c.p.muted, nil, true)
        local rfUnit = d.rfUnit == "dB" and "dB" or "%"
        c:text(350, 35, number(d.rf, 0) .. rfUnit, 116, 27, finite(d.rf) and c.p.climb or c.p.muted)
        if finite(d.rf) and rfUnit == "%" then
            for i = 1, 4 do
                c:rect(351 + (i - 1) * 11, 91 - i * 5, 7, i * 5,
                    d.rf >= i * 20 and c.p.climb or c.p.track)
            end
        end
        c:text(487, 15, "RX " .. number(d.rxVoltage, 1) .. " V", 133, 27, d.rxLow and c.p.red or c.p.fg)
        c:text(487, 61, "TX " .. number(d.txVoltage, 1) .. " V", 133, 25, c.p.muted)
        c:text(640, 18, timer(d.flightTime), 136, 44, c.p.fg, "right")
        c:text(640, 77, "FLIGHT TIME", 136, 17, c.p.muted, "right", true)
        c:line(24, 103, 776, 103, c.p.line)
    end
    local function footer(c)
        if c.cfg.style==1 then return end
        c:text(24, 463, "SoarDeck", 112, 14, c.p.muted, nil, true)
        local message = c.data.preview and "SYNTHETIC PREVIEW" or c.data.rxLow and "LOW RX VOLTAGE"
            or c.data.live == false and "TELEMETRY UNAVAILABLE"
            or c.data.message or c.data.audioMode and "VARIO AUDIO " .. clean(c.data.audioMode) or ""
        local tone = (c.data.live == false or c.data.rxLow) and not c.data.preview and c.p.red
            or c.data.message and not c.data.preview and c.p.yellow or c.p.muted
        c:text(270, 463, message, 506, 14, tone, "right", true)
    end
    local function modelImage(c, x, y, w, h)
        if c.recordPlan then recordImage(c,x,y,w,h);return end
        local widget = c.widget
        if widget.bitmap then
            local iw = finite(widget.bitmapWidth) and math.max(1, widget.bitmapWidth) or 290
            local ih = finite(widget.bitmapHeight) and math.max(1, widget.bitmapHeight) or 191
            local fit = math.min(w * c.sx / iw, h * c.sy / ih)
            local pw, ph = math.max(1, round(iw * fit)), math.max(1, round(ih * fit))
            local px = clamp(round(x * c.sx + (w * c.sx - pw) / 2), 0, c.width - pw)
            local py = clamp(round(y * c.sy + (h * c.sy - ph) / 2), 0, c.height - ph)
            local ok=c.api.drawBitmap and pcall(c.api.drawBitmap,px,py,widget.bitmap,pw,ph)
            if ok then return end
        end
        c:text(x, y + h * 0.36, "MODEL IMAGE", w, 23, c.p.muted, "center", true)
        c:text(x + 10, y + h * 0.57, widget.imageError or "Choose an image in setup", w - 20, 20, c.p.muted, "center", true)
    end
    local function batteryColor(c, percent, b)
        if not finite(percent) then return c.p.muted end
        if b.method==4 and b.band then
            if b.band=="red" or percent<=(c.cfg.batteryReserve or 30) then return c.p.red end
            if b.band=="yellow" and not b.accepted then return c.p.yellow end
            return c.p.green
        end
        local reserve = c.cfg.batteryReserve or 30
        if percent <= reserve then return c.p.red end
        if percent <= reserve + 5 then return c.p.orange end
        if percent <= reserve + 10 then return c.p.yellow end
        return c.p.green
    end
    local function batteryMethod(b)
        if b.method == 4 then return "SMART EST", true end
        local method = clean(b.method):lower()
        if b.method == 3 or method:find("volt", 1, true) or method == "estimate" then return "VOLTAGE ESTIMATE", true end
        if b.method == 2 or method == "%" or method:find("percent", 1, true) then return "% SENSOR", false end
        return "mAh SENSOR", false
    end
    local function batteryStatus(b)
        local status = clean(b.status)
        if b.method == 4 then
            if status == "SMART EST" then return nil end
            return status, b.reason == "setup" or b.reason == "range" or b.reason == "blocked"
                or status == "COUNTER RESET" or status == "LOW START"
        end
        local key = status:lower():gsub("[%s_-]", "")
        if key:find("cells", 1, true) then return "CHECK CELLS/TYPE", true end
        if key == "blocked" then return "CHECK PACK/COUNTER", true end
        if b.counterReset == true or b.reason == "counter-reset" then return "COUNTER RESET", true end
        if key == "" or key == "ok" or key == "ready" or key == "valid" or key == "accepted"
            or key == "percent" or key == "estimate" then return nil end
        if key == "checking" or key == "pending" or key == "checkingpack" then return "CHECKING PACK" end
        if key:find("reset", 1, true) then return "COUNTER RESET" end
        if key == "mismatch" or key == "check" or key == "manual" then return "CHECK PACK/COUNTER" end
        if key == "unknown" or key == "unavailable" or key == "offline" or key == "telemetrylost" or key == "missing" then return "NO BATTERY DATA" end
        if key == "config" then return "SETUP BATTERY", true end
        if key == "clock" then return "RECHECK BATTERY" end
        return status:upper()
    end
    local function motorState(c)
        if c.data.motorKnown==false then return "MOTOR --",c.p.muted end
        if c.data.motorActive == true then return "MOTOR ON", c.p.yellow end
        if c.data.motorReady == true then return "MOTOR READY", c.p.climb end
        if c.data.motorActive == false then return "MOTOR OFF", c.p.muted end
        return "MOTOR --", c.p.muted
    end
    -- Snap the two outer edges before insetting one physical pixel on smaller screens.
    local function batteryEdges(start, size, scale)
        if scale >= 1 then return start, start + size - 1, 1 end
        local pixel = 1 / scale
        return floor(start * scale + 0.5) * pixel, (floor((start + size) * scale + 0.5) - 1) * pixel, pixel
    end
    local function batterySegments(c, x, y, w, h, percent, color)
        local edge = c.cfg.style == 4 and c.p.muted or c.p.line
        local left, right, dx = batteryEdges(x, w, c.sx)
        local top, bottom, dy = batteryEdges(y, h, c.sy)
        c:rect(x, top, w, dy, edge); c:rect(x, bottom, w, dy, edge)
        c:rect(left, y, dx, h, edge); c:rect(right, y, dx, h, edge)
        c:rect(x + w, y + h * 0.3, 4, h * 0.4, edge)
        local inner = w - 8
        for i = 1, 10 do
            local bx, bw = x + 4 + (i - 1) * inner / 10, inner / 10 - 2
            c:rect(bx, y + 4, bw, h - 8, c.p.track)
            local amount = finite(percent) and clamp(percent / 10 - (i - 1), 0, 1) or 0
            if amount > 0 then c:rect(bx, y + 4, bw * amount, h - 8, color) end
        end
    end
    local function battery(c, x, y, w, h, strip)
        local b = type(c.data.battery) == "table" and c.data.battery or {}
        local percent = finite(b.percent) and b.percent >= 0 and b.percent <= 100 and b.percent or nil
        local color, method, estimated = batteryColor(c, percent, b), batteryMethod(b)
        local smart = b.method == 4
        local status, critical = batteryStatus(b)
        local statusColor = critical and c.p.red or status=="ACCEPT PACK" and c.p.yellow or c.p.orange
        local motor, motorColor = motorState(c)
        if strip then
            c:text(x, y, smart and status and percent and method or "MOTOR BATTERY", w * 0.28, 17, c.p.muted, nil, true)
            c:text(x + w * 0.28, y, motor, w * 0.21, 17, motorColor, nil, true)
            c:text(x + w * 0.5, y, status or method, w * 0.5, 17, status and statusColor or c.p.muted, "right", true)
            batterySegments(c, x, y + 28, w * 0.25, 24, percent, color)
            c:text(x + w * 0.28, y + 23, number(percent, 0) .. "%" .. (estimated and not smart and " EST" or ""), w * 0.2, 34, color)
            c:text(x + w * 0.5, y + 23, number(b.voltage, 1) .. " V", w * 0.2, 32, c.p.fg)
            local extra = (smart or not estimated) and number(b.remaining, 0) .. " mAh"
                or finite(b.cellMin) and "MIN " .. number(b.cellMin, 2) .. " V" or ""
            c:text(x + w * 0.73, y + 26, extra, w * 0.27, 28, c.p.fg, "right")
            return
        end
        local separateMotorState=smart or c.data.motorReady~=nil
        c:text(x, y, separateMotorState and motor or "MOTOR BATTERY", w, 17,
            separateMotorState and motorColor or c.p.muted, nil, true)
        batterySegments(c, x, y + 28, w * 0.64, 26, percent, color)
        c:text(x + w * 0.69, y + 21, number(percent, 0) .. "%", w * 0.31, 37, color, "right")
        local rowY = h < 115 and 54 or 63
        c:text(x, y + rowY, number(b.voltage, 1) .. " V", w * 0.49, 26, c.p.fg)
        local extra = (smart or not estimated) and number(b.remaining, 0) .. " mAh"
            or finite(b.cellMin) and number(b.cellMin, 2) .. " V MIN" or "ESTIMATE"
        c:text(x + w * 0.5, y + rowY + 1, extra, w * 0.5, 25, c.p.fg, "right")
        if w < 220 then
            if status == "CHECK PACK/COUNTER" then status = "CHECK PACK"
            elseif status == "CHECK CELLS/TYPE" then status = "CHECK CELLS"
            elseif status == "NO BATTERY DATA" then status = "NO DATA" end
        end
        local footer=status or (separateMotorState and method)
            or (estimated and "VOLT EST / " .. motor:sub(7) or motor)
        c:text(x, y + h - 17, footer, w, 17,
            status and statusColor or separateMotorState and c.p.muted or motorColor, nil, true)
    end
    local function staticDial(c,cx,cy,radius,vario,maximum,factor)
        local geometry={lines={},labels={}}
        local sx,sy=c.sx,c.sy
        local scaleX,scaleY=math.min(sx,sy)/sx,math.min(sx,sy)/sy
        local edgeX,edgeY=c.width-1,c.height-1
        local function pixel(value,scale,edge)
            local n=floor(value*scale+0.5)
            return n<0 and 0 or n>edge and edge or n
        end
        local ticks=vario and 20 or 16
        for i=0,ticks do
            local v=vario and -maximum+i*maximum*2/ticks or i*maximum/ticks
            local angle=vario and pi-v/maximum*2.4 or pi*1.25-v/maximum*pi*1.5
            local major=i%(vario and 2 or 4)==0
            local r1,r2=radius-(major and 15 or 9),radius-4
            local tone=vario and v>0 and "climb" or vario and v<0 and "yellow" or "muted"
            local l=geometry.lines
            l[#l+1]=pixel(cx+cos(angle)*r1*scaleX,sx,edgeX)
            l[#l+1]=pixel(cy-sin(angle)*r1*scaleY,sy,edgeY)
            l[#l+1]=pixel(cx+cos(angle)*r2*scaleX,sx,edgeX)
            l[#l+1]=pixel(cy-sin(angle)*r2*scaleY,sy,edgeY)
            l[#l+1]=tone
            if major and(not(c.small and c.imperial and vario)or i==0 or i==ticks/2 or i==ticks)then
                local displayed=v*factor
                local decimals=vario and not c.imperial and math.abs(displayed-round(displayed))>0.001 and 1 or 0
                local x=cx+cos(angle)*(radius-32)*scaleX-28
                local y=cy-sin(angle)*(radius-32)*scaleY-8
                local text=number(displayed,decimals,vario and v~=0)
                local pw,ph=math.max(0,floor(56*sx)),math.max(0,floor(17*sy))
                geometry.labels[i]={text,pw,ph,pw.."|"..ph.."|1|"..text,x*sx,y*sy}
            end
        end
        return geometry
    end
    local function dialStaticKey(c,cx,cy,radius,kind,maximum,factor)
        return c.width.."/"..c.height.."/"..cx.."/"..cy.."/"..radius.."/"..kind.."/"..maximum.."/"..factor
    end
    local function dial(c, cx, cy, radius, kind)
        local vario = kind == "vario"
        local value = vario and c.data.vario or kind == "airspeed" and c.data.airspeed or c.data.altitude
        local factor = vario and c.varioFactor or kind == "airspeed" and c.speedFactor or c.altFactor
        local unit = vario and c.varioUnit or kind == "airspeed" and c.speedUnit or c.altUnit
        local label = vario and "VARIO / " .. unit or kind == "airspeed" and "AIRSPEED (IAS)" or altitudeLabel(c)
        local maximum = vario and varioScale(c) or kind == "airspeed" and 160 or 1000
        local scaleX, scaleY = math.min(c.sx, c.sy) / c.sx, math.min(c.sx, c.sy) / c.sy
        local rx, ry = radius * scaleX, radius * scaleY
        c:circle(cx, cy, radius, c.p.line)
        local ticks = vario and 20 or 16
        local geometry=c.widget._soarDialGeometry
        geometry=geometry and geometry[dialStaticKey(c,cx,cy,radius,kind,maximum,factor)]
        for i = 0, ticks do
            if geometry then
                local at=i*5+1;local l=geometry.lines
                if c.recordPlan then recordPrimitive(c,2,l[at+4],l[at],l[at+1],l[at+2],l[at+3])
                else c:color(c.p[l[at+4]])
                    if c.api.drawLine then c.api.drawLine(l[at],l[at+1],l[at+2],l[at+3]) end
                end
                local spec=geometry.labels[i]
                if spec then c:text(0,0,spec[1],0,0,c.p.muted,"center",true,spec) end
            else
            local v = vario and -maximum + i * maximum * 2 / ticks or i * maximum / ticks
            local angle = vario and pi - v / maximum * 2.4 or pi * 1.25 - v / maximum * pi * 1.5
            local major = i % (vario and 2 or 4) == 0
            local r1, r2 = radius - (major and 15 or 9), radius - 4
            local tone = vario and v > 0 and c.p.climb or vario and v < 0 and c.p.yellow or c.p.muted
            c:line(cx + cos(angle) * r1 * scaleX, cy - sin(angle) * r1 * scaleY,
                cx + cos(angle) * r2 * scaleX, cy - sin(angle) * r2 * scaleY, tone)
            local labelTick = major and (not (c.small and c.imperial and vario) or i == 0 or i == ticks / 2 or i == ticks)
            if labelTick then
                local displayed = v * factor
                local decimals = vario and not c.imperial and math.abs(displayed - round(displayed)) > 0.001 and 1 or 0
                c:text(cx + cos(angle) * (radius - 32) * scaleX - 28, cy - sin(angle) * (radius - 32) * scaleY - 8,
                    number(displayed, decimals, vario and v ~= 0), 56, 17, c.p.muted, "center", true)
            end
            end
        end
        if finite(value) then
            local clamped = vario and clamp(value, -maximum, maximum) or clamp(value, 0, maximum)
            local angle = vario and pi - clamped / maximum * 2.4 or pi * 1.25 - clamped / maximum * pi * 1.5
            c:line(cx, cy, cx + cos(angle) * rx * 0.68, cy - sin(angle) * ry * 0.68,
                vario and signColor(c, value) or c.p.fg)
            c:circle(cx, cy, 5, c.p.line, true)
        end
        local labelWidth = vario and rx * 1.64 or rx * 1.3
        c:text(cx - labelWidth / 2, cy + ry * 0.12, label, labelWidth, 18, c.p.muted, "center", true)
        c:text(cx - rx * 0.82, cy + ry * 0.31, number(converted(value, factor), vario and not c.imperial and 1 or 0, vario),
            rx * 1.64, ry * (c.small and c.imperial and 0.29 or 0.36), vario and signColor(c, value) or c.p.fg, "center")
        if not vario then c:text(cx - rx * 0.7, cy + ry * 0.68, unit, rx * 1.4, 18, c.p.muted, "center", true) end
        if vario and c.data.derived then
            c:text(cx - rx * 0.6, cy - ry * 0.37, "DERIVED", rx * 1.2, 17, c.p.muted, "center", true)
        end
    end
    local function niceStep(range)
        if range <= 0 then return 1 end
        local power = 10 ^ math.floor(math.log(range) / math.log(10))
        local fraction = range / power
        return (fraction <= 1 and 1 or fraction <= 2 and 2 or fraction <= 5 and 5 or 10) * power
    end
    local function historySpan(cfg)
        return finite(cfg.historySeconds) and clamp(cfg.historySeconds, 15, 600) or 120
    end
    -- Logical bins do not depend on LCD dimensions. The controller can prepare
    -- the maximum 100-bin view before the widget is first revealed. A narrower
    -- actual viewport is always rebinned using its measured width in paint.
    local function historyMatches(cached,widget,kind,factor,span,count)
        if not cached then return false end
        local history=type(widget.history)=="table" and widget.history or EMPTY_HISTORY
        local tail=type(history[#history])=="table" and history[#history] or EMPTY_HISTORY
        return cached.history==history and cached.length==#history and cached.time==tail.x
            and cached.altitude==tail.altitude and cached.vario==tail.vario and cached.motor==tail.motor
            and cached.revision==widget.historyRevision and cached.kind==kind and cached.factor==factor
            and cached.span==span and cached.count==count
    end
    local function historyInput(widget, kind, factor, span, count)
        local history = type(widget.history) == "table" and widget.history or EMPTY_HISTORY
        local length = #history
        local tail = type(history[length]) == "table" and history[length] or EMPTY_HISTORY
        local cached = widget._soarGraphInput
        local sameSamples = cached and cached.history == history and cached.length == length
            and cached.time == tail.x and cached.altitude == tail.altitude and cached.vario == tail.vario
            and cached.motor == tail.motor and cached.revision == widget.historyRevision
            and cached.kind == kind and cached.factor == factor and cached.span == span
        if sameSamples and cached.count == count then return cached end
        local first, finish, minValue, maxValue, minInterval, start, samples, maxGap
        if sameSamples then
            start, samples, minValue, maxValue, maxGap = cached.start, cached.samples, cached.minValue, cached.maxValue, cached.maxGap
        else
        first, samples = math.max(1, length - 599), {}
        for i = length, first, -1 do
            local point = history[i]
            if type(point) == "table" and finite(point.x) then finish = point.x; break end
        end
        finish = finish or 0
        start = finish - span
        local previousTime, sampleCount = nil, 0
        for i = first, length do
            local point = history[i]
            if type(point) == "table" and finite(point.x) and point.x >= start and point.x <= finish then
                if previousTime and point.x > previousTime then
                    local interval = point.x - previousTime
                    if not minInterval or interval < minInterval then minInterval = interval end
                end
                previousTime = point.x
                local value = point[kind]
                if finite(value) then
                    value = value * factor
                    if not minValue or value < minValue then minValue = value end
                    if not maxValue or value > maxValue then maxValue = value end
                else
                    value = false
                end
                samples[sampleCount + 1], samples[sampleCount + 2], samples[sampleCount + 3] = point.x, value, point.motor == true
                sampleCount = sampleCount + 3
            end
        end
        maxGap = math.max(3, (minInterval or 1) * 2.5)
        end
        local bins = {}
        for i = 1, #samples, 3 do
            local time, value = samples[i], samples[i + 1]
            local index = floor((time - start) / span * (count - 1)) + 1
            if index < 1 then index = 1 elseif index > count then index = count end
            if value then
                local previousBin = bins[index]
                if previousBin then
                    previousBin.value, previousBin.time, previousBin.motor = value, time, samples[i + 2]
                else
                    bins[index] = {value=value,time=time,motor=samples[i + 2],gapBefore=previousBin == false or nil}
                end
            else
                -- False marks an explicit reception gap without allocating an
                -- object for every missing sample during a hidden interval.
                bins[index] = false
            end
        end
        cached = {history=history,length=length,time=tail.x,altitude=tail.altitude,vario=tail.vario,motor=tail.motor,
            revision=widget.historyRevision,kind=kind,factor=factor,span=span,count=count,bins=bins,
            start=start,minValue=minValue,maxValue=maxValue,maxGap=maxGap,samples=samples}
        widget._soarGraphInput = cached
        return cached
    end
    local function graph(c, x, y, w, h, requestedKind)
        if c.recordPlan then recordGraph(c,x,y,w,h,requestedKind);return end
        local kind = requestedKind or (c.cfg.historyKind == 2 and "vario" or "altitude")
        local factor = kind == "vario" and c.varioFactor or c.altFactor
        local unit = kind == "vario" and c.varioUnit or c.altUnit
        local title = kind == "vario" and "VARIO HISTORY" or altitudeLabel(c) == "ALT SENSOR"
            and "ALTITUDE HISTORY (SENSOR)" or "ALTITUDE HISTORY (REL)"
        local span = historySpan(c.cfg)
        local px, py, pw, ph = x + 43, y + 27, math.max(20, w - 48), math.max(18, h - 49)
        local count = math.max(8, math.min(100, floor(pw * c.sx / 3)))
        local projections=c.widget._soarGraphProjections
        local projected=projections and projections[c.width.."/"..c.height]
        local input
        if projected and historyMatches(projected.input,c.widget,kind,factor,span,count) then input=projected.input
        else input=historyInput(c.widget,kind,factor,span,count);projected=nil end
        local prepared = projected or c.widget._soarGraphCache
        if not prepared or prepared.input ~= input or prepared.width ~= c.width or prepared.height ~= c.height
            or prepared.x ~= x or prepared.y ~= y or prepared.w ~= w or prepared.h ~= h
            or prepared.altitudeLabel ~= altitudeLabel(c) or prepared.varioScale ~= varioScale(c) then
        local bins, start, minValue, maxValue, maxGap = input.bins, input.start, input.minValue, input.maxValue, input.maxGap
        if kind == "vario" then
            local scale = varioScale(c) * factor
            maxValue = math.max(scale, math.abs(minValue or 0), math.abs(maxValue or 0))
            minValue = -maxValue
        else
            minValue, maxValue = minValue or 0, maxValue or 0
            local minimumRange = 20 * factor
            if maxValue - minValue < minimumRange then
                local middle = (minValue + maxValue) / 2
                minValue, maxValue = middle - minimumRange / 2, middle + minimumRange / 2
            end
            local step = niceStep((maxValue - minValue) / 3)
            minValue, maxValue = math.floor(minValue / step) * step, math.ceil(maxValue / step) * step
        end
        local range = math.max(0.0001, maxValue - minValue)
        local function pointY(value) return py + ph - clamp((value - minValue) / range, 0, 1) * ph end
        prepared = {input=input,width=c.width,height=c.height,x=x,y=y,w=w,h=h,
            altitudeLabel=altitudeLabel(c),varioScale=varioScale(c),bands = {}, grid = {}, axes = {}, trace = {},
            px = px, py = py, pw = pw, ph = ph, title = title .. " / " .. number(span, 0) .. " s"}
        local sx, sy, edgeX, edgeY = c.sx, c.sy, c.width - 1, c.height - 1
        local function pixelX(value)
            local pixel = floor(value * sx + 0.5)
            if pixel < 0 then return 0 end
            if pixel > edgeX then return edgeX end
            return pixel
        end
        local function pixelY(value)
            local pixel = floor(value * sy + 0.5)
            if pixel < 0 then return 0 end
            if pixel > edgeY then return edgeY end
            return pixel
        end
        local function line(target, x1, y1, x2, y2, color)
            target[#target + 1] = {pixelX(x1), pixelY(y1), pixelX(x2), pixelY(y2), color}
        end
        local function rectangle(target, rx, ry, rw, rh)
            local left, top = clamp(round(rx * c.sx), 0, c.width), clamp(round(ry * c.sy), 0, c.height)
            local right, bottom = clamp(round((rx + rw) * c.sx), 0, c.width), clamp(round((ry + rh) * c.sy), 0, c.height)
            if right > left and bottom > top then
                -- Only graph motor bands use this helper. They are opaque,
                -- same-colored rectangles painted in one block before the grid.
                -- Join only touching/overlapping integer intervals of identical
                -- vertical extent; preserve every real pixel gap and ordering.
                local last=target[#target]
                if last and last[2]==top and last[4]==bottom-top
                    and left>=last[1] and left<=last[1]+last[3] then
                    if right>last[1]+last[3] then last[3]=right-last[1]end
                else target[#target + 1] = {left, top, right - left, bottom - top}end
            end
        end
        for i = 0, 3 do
            local value = minValue + range * i / 3
            local yy = py + ph - i * ph / 3
            line(prepared.grid, px, yy, px + pw, yy)
            prepared.axes[#prepared.axes + 1] = {yy - 8, number(value, kind == "vario" and not c.imperial and 1 or 0)}
        end
        for i = 0, 4 do line(prepared.grid, px + i * pw / 4, py, px + i * pw / 4, py + ph) end
        if minValue <= 0 and maxValue >= 0 then
            prepared.zero = {}
            line(prepared.zero, px, pointY(0), px + pw, pointY(0))
        end
        local previousTime, previousX, previousY, hasValue
        for index = 1, count do
            local point = bins[index]
            if point and point.motor then
                rectangle(prepared.bands, px + (index - 1) / (count - 1) * pw, py, math.max(1, pw / (count - 1)), ph)
            end
            if point == false then previousTime = nil
            elseif point then
                -- A later valid sample in this bin must not erase a reception gap.
                if point.gapBefore then previousTime = nil end
                hasValue = true
                local xx, yy = px + (point.time - start) / span * pw, pointY(point.value)
                local pixelXX, pixelYY = pixelX(xx), pixelY(yy)
                if previousTime and point.time - previousTime <= maxGap then
                    prepared.trace[#prepared.trace + 1] = {previousX, previousY, pixelXX, pixelYY,
                        kind == "vario" and point.value < 0 and "yellow" or "climb"}
                else
                    -- A zero-length stroke is a visible point without inventing a connection.
                    prepared.trace[#prepared.trace + 1] = {pixelXX, pixelYY, pixelX(xx + 1), pixelYY, "climb"}
                end
                previousTime, previousX, previousY = point.time, pixelXX, pixelYY
            end
        end
        prepared.hasValue = hasValue
        c.widget._soarGraphCache = prepared
        end
        c.widget._soarGraphCache=prepared
        if c.prepareOnly then return end
        paintGraph(c,prepared,x,y,w,h,unit,span)
    end
    paintGraph=function(c,prepared,x,y,w,h,unit,span)
        c:text(x, y, prepared.title, w, 17, c.p.muted, nil, true)
        c:color(c.p.motor)
        for _, r in ipairs(prepared.bands) do if c.api.drawFilledRectangle then c.api.drawFilledRectangle(r[1],r[2],r[3],r[4]) end end
        c:color(c.p.grid)
        for _, l in ipairs(prepared.grid) do if c.api.drawLine then c.api.drawLine(l[1],l[2],l[3],l[4]) end end
        if prepared.zero then
            c:color(c.p.line)
            local l = prepared.zero[1]; if c.api.drawLine then c.api.drawLine(l[1],l[2],l[3],l[4]) end
        end
        local axisHeight = c.cache.heights[c.smallFonts[#c.smallFonts]] or 14
        local compactAxes = prepared.ph * c.sy < 3 * (axisHeight + 2)
        for index, axis in ipairs(prepared.axes) do
            if not compactAxes or index == 1 or index == #prepared.axes then
                local axisY = axis[1]
                -- The fixed native XS font does not shrink with a short,
                -- wide widget. Keep the bottom tick clear of its unit label;
                -- full-height plots already have sufficient separation.
                local unitY = prepared.py + prepared.ph + 7
                if index == 1 and (unitY - axisY) * c.sy < axisHeight then
                    axisY = unitY - (axisHeight + 2) / c.sy
                end
                c:text(x, axisY, axis[2], 36, 17, c.p.muted, "right", true)
            end
        end
        for _, l in ipairs(prepared.trace) do
            c:color(c.p[l[5]]); if c.api.drawLine then c.api.drawLine(l[1],l[2],l[3],l[4]) end
        end
        local px, py, pw, ph = prepared.px, prepared.py, prepared.pw, prepared.ph
        if not prepared.hasValue then c:text(px, py + ph / 2 - 10, "NO HISTORY", pw, 21, c.p.muted, "center", true) end
        c:text(x, py + ph + 7, unit, 36, 17, c.p.muted, nil, true)
        c:text(px, py + ph + 7, "-" .. number(span, 0) .. " s", 90, 17, c.p.muted, nil, true)
        c:text(px + pw - 70, py + ph + 7, "0 s", 70, 17, c.p.muted, "right", true)
    end
    local function average(c, x, y, w)
        local seconds = finite(c.cfg.avgSeconds) and clamp(c.cfg.avgSeconds, 1, 60) or 10
        stat(c, x, y, w, "AVG " .. number(seconds, 0) .. " s", converted(c.data.average, c.varioFactor),
            c.varioUnit, signColor(c, c.data.average), true)
    end
    local function maximum(c, x, y, w)
        stat(c, x, y, w, "MAX HEIGHT", converted(c.data.maxAltitude, c.altFactor), c.altUnit)
    end
    local function deck(c,motor,photo)
        local d,p=c.data,c.p
        local x,v,width=photo and 312 or 24,photo and 558 or 422,photo and 218 or 354
        local cells=c.cfg.cellCount
        local label=motor and ("Motor glider"..(finite(cells) and cells>0 and " / "..cells.."S" or "")) or "Sailplane"
        local title="SOARDECK"..(not photo and " / "..string.upper(label) or "")
        if d.preview then title="SOARDECK / SYNTHETIC PREVIEW" end
        c:rect(24,18,5,51,p.climb)
        c:text(40,14,title,286,21,d.preview and p.yellow or p.climb,nil,true)
        c:text(40,39,d.modelName or c.cfg.modelName or "SoarDeck",286,33,p.fg)
        c:text(340,32,"RF",54,21,p.muted,nil,true)
        c:text(390,29,number(d.rf,0)..(d.rfUnit=="dB" and "dB" or "%"),89,27,p.fg,"right")
        c:text(503,18,"RX",36,21,p.muted,nil,true)
        c:text(503,46,"TX",36,21,p.muted,nil,true)
        c:text(539,15,number(d.rxVoltage,1).." V",85,26,d.rxLow and p.red or p.fg,"right")
        c:text(539,43,number(d.txVoltage,1).." V",85,26,p.fg,"right")
        c:rect(641,18,1,51,p.line)
        c:text(649,17,timer(d.flightTime),127,44,p.fg,"right")
        c:text(649,52,"FLIGHT TIME",127,21,p.muted,"right",true)
        c:line(24,87,776,87,p.line);c:line(24,344,776,344,p.line)
        if photo then
            modelImage(c,24,110,244,181)
            c:text(24,306,label,244,21,p.muted,"center",true)
            c:line(287,106,287,326,p.line)
        end
        local y=photo and 129 or 114
        local vy=photo and 163 or 155
        local h=photo and 78 or 99
        local rule=photo and 236 or 244
        local decimals=c.imperial and 0 or 1
        c:text(x,y,altitudeLabel(c),width,22,p.muted,nil,true)
        c:text(v,y,d.derived and "VARIO / DERIVED" or "VARIO / BARO",width,22,p.muted,nil,true)
        c:text(x,vy,number(converted(d.altitude,c.altFactor),0).." "..c.altUnit,width,h,p.fg)
        c:text(v,vy,number(converted(d.vario,c.varioFactor),decimals,true).." "..c.varioUnit,width,h,signColor(c,d.vario))
        c:line(x,rule,x+width,rule,p.line);c:line(v,rule,776,rule,p.line)
        maximum(c,x,rule+12,width)
        average(c,v,rule+12,width)
        local message=d.rxLow and "LOW RX VOLTAGE" or d.live==false and "TELEMETRY UNAVAILABLE" or d.message
            or not finite(d.vario) and "VARIO LOST" or not finite(d.altitude) and "ALTITUDE LOST"
        if message then c:text(x,320,message,776-x,21,(d.rxLow or d.live==false) and p.red or p.yellow,nil,true) end
        if motor then
            local start=photo and 266 or 432
            local span=776-start
            if photo then
                local limit=varioScale(c)
                c:text(24,372,"VARIO / "..c.varioUnit,196,21,p.muted,nil,true)
                local ratio=finite(d.vario) and clamp(d.vario/limit,-1,1) or 0
                for i=0,19 do
                    local pos=(i-9.5)/10
                    c:rect(24+i*9.8,407,8.8,13,pos*ratio>0 and math.abs(pos)<=math.abs(ratio) and signColor(c,d.vario) or p.track)
                end
                c:rect(121,403,2,21,p.fg)
                local scale=number(limit*c.varioFactor,limit%1~=0 and not c.imperial and 1 or 0)
                c:text(24,429,"-"..scale,75,21,p.muted,nil,true)
                c:text(99,429,"0",46,21,p.muted,"center",true)
                c:text(145,429,"+"..scale,75,21,p.muted,"right",true)
            else graph(c,24,355,360,110,"altitude") end
            c:line(start-25,363,start-25,462,p.line)
            local b=d.battery or {}
            local percent=b.percent
            local color=batteryColor(c,percent,b)
            local status,critical=batteryStatus(b)
            if not status and finite(percent) and percent<=(c.cfg.batteryReserve or 30) then status,critical="LOW BATTERY",true end
            local method,est=batteryMethod(b)
            local state,tone=motorState(c)
            if d.motorKnown==false then state,tone="MOTOR --",p.orange end
            c:text(start,370,b.method==4 and status and method or "MOTOR BATTERY",span*.56,22,p.muted,nil,true)
            c:text(start+span*.56,370,state,span*.44,22,tone,"right",true)
            c:text(start,397,number(percent,0).."%",span*.26,38,color)
            c:text(start+span*.26,397,number(b.voltage,1).." V",span*.34,38,p.fg,"center")
            local info=est and b.method~=4 and (finite(b.cellMin) and "MIN "..number(b.cellMin,2).." V" or "EST")
                or number(b.remaining,0).." mAh"
            c:text(start+span*.6,397,info,span*.4,38,p.fg,"right")
            c:rect(start,443,span,8,p.track)
            if finite(percent) and percent>0 then c:rect(start,443,span*clamp(percent/100,0,1),8,color) end
            if status or est then c:text(start,454,status or method,span,21,
                critical and p.red or status=="ACCEPT PACK" and p.yellow or status and p.orange or p.muted,"right",true) end
        else graph(c,24,355,752,110,"altitude") end
    end
    local function classic(c, motor, photo)
        if photo then
            modelImage(c, 24, 118, 349, 151)
            altitude(c, 24, motor and 270 or 280, 335, motor and 78 or 107)
            dial(c, 590, motor and 250 or 252, motor and 135 or 143, "vario")
            if motor then
                c:text(24, 355, "AVG " .. number(converted(c.data.average, c.varioFactor), c.imperial and 0 or 1, true)
                    .. " " .. c.varioUnit, 230, 31, signColor(c, c.data.average))
                c:text(265, 355, "MAX " .. number(converted(c.data.maxAltitude, c.altFactor), 0)
                    .. " " .. c.altUnit, 255, 31, c.p.fg)
                battery(c, 24, 401, 752, 58, true)
            else
                average(c, 24, 400, 233); maximum(c, 283, 400, 230)
                stat(c, 548, 400, 228, "FLIGHT GAIN", converted(c.data.gain, c.altFactor), c.altUnit, c.p.climb, true)
            end
        elseif c.cfg.showAirspeed == true then
            if motor then
                dial(c, 166, 253, 129, "vario")
                altitude(c, 318, 133, 184, 116, true); maximum(c, 325, 281, 177)
                dial(c, 650, 248, 117, "airspeed")
                average(c, 24, 391, 229)
                battery(c, 300, 388, 476, 62, true)
            else
                dial(c, 149, 254, 116, "airspeed")
                dial(c, 400, 251, 133, "vario")
                dial(c, 655, 254, 116, "altitude")
                average(c, 24, 397, 229); maximum(c, 283, 397, 230)
                stat(c, 548, 397, 228, "FLIGHT GAIN", converted(c.data.gain, c.altFactor), c.altUnit, c.p.climb, true)
            end
        else
            altitude(c, 35, 136, 337, 136)
            dial(c, 586, 254, 140, "vario")
            if motor then
                average(c, 35, 291, 315); maximum(c, 35, 365, 315)
                battery(c, 392, 394, 384, 62, true)
            else
                average(c, 35, 302, 337)
                maximum(c, 35, 389, 337)
                stat(c, 454, 397, 322, "FLIGHT GAIN", converted(c.data.gain, c.altFactor), c.altUnit, c.p.climb, true)
            end
        end
    end
    local function thermalAverage(c,x,y,w,h)
        c:text(x,y,"AVG "..number(c.cfg.avgSeconds or 10,0).." s / "..c.varioUnit,w,21,c.p.muted,nil,true)
        c:text(x,y+22,number(converted(c.data.average,c.varioFactor),c.imperial and 0 or 1,true),
            w,h-22,signColor(c,c.data.average))
    end
    local function thermal(c, motor, photo)
        if photo then
            modelImage(c, 24, 117, 303, 140)
            altitude(c, 349, 127, 200, 100)
            thermalAverage(c,574,122,202,110)
            stat(c,349,235,200,varioLabel(c),converted(c.data.vario,c.varioFactor),c.varioUnit,signColor(c,c.data.vario),true)
            maximum(c, 574, 235, 202)
            if motor then
                graph(c, 24, 313, 548, 136)
                battery(c, 598, 317, 178, c.cfg.showGroundspeed == true and 105 or 131)
                if c.cfg.showGroundspeed == true then
                    c:text(598, 428, "GPS GND " .. number(converted(c.data.groundspeed, c.speedFactor), 0) .. " " .. c.speedUnit,
                        178, 24, c.p.fg)
                end
            else graph(c, 24, 313, 752, 136) end
        elseif motor then
            altitude(c, 24, 122, 282, 115)
            thermalAverage(c,331,122,260,115)
            battery(c, 612, 123, 164, 124)
            graph(c, 24, 265, 752, 136)
            local b = type(c.data.battery) == "table" and c.data.battery or {}
            local _, estimated = batteryMethod(b)
            if c.small then
                c:text(24, 425, "VARIO " .. number(converted(c.data.vario, c.varioFactor), c.imperial and 0 or 1, true)
                    .. " " .. c.varioUnit, 260, 23, signColor(c, c.data.vario))
                c:text(310, 425, "MOTOR " .. timer(c.data.motorTime), 217, 23, c.p.fg)
                c:text(553, 425, not estimated and number(b.remaining, 0) .. " mAh"
                    or "MAX " .. number(converted(c.data.maxAltitude, c.altFactor), 0) .. " " .. c.altUnit, 223, 23, c.p.fg)
            else
                stat(c,24,405,250,varioLabel(c),converted(c.data.vario,c.varioFactor),c.varioUnit,signColor(c,c.data.vario),true)
                c:text(310, 405, "MOTOR TIME", 217, 17, c.p.muted, nil, true)
                c:text(310, 428, timer(c.data.motorTime), 217, 35, c.p.fg)
                if not estimated then stat(c, 553, 405, 223, "REMAINING", b.remaining, "mAh")
                else maximum(c, 553, 405, 223) end
            end
        else
            altitude(c, 24, 121, 282, 117)
            thermalAverage(c,329,121,200,128)
            digitalVario(c, 553, 121, 223, 117)
            graph(c, 24, 265, 752, 184, c.cfg.historyKind == 1 and "altitude" or "vario")
        end
    end
    local function daylight(c, motor, photo)
        if photo then
            modelImage(c, 24, 125, 318, motor and 206 or 245)
            altitude(c, 372, 123, 404, 119)
            digitalVario(c, 372, 264, 404, 116)
            if motor then battery(c, 24, 397, 752, 61, true)
            else
                average(c, 24, 398, 338); maximum(c, 402, 398, 374)
            end
        else
            altitude(c, 24, 125, 348, 175)
            digitalVario(c, 413, 125, 363, 175)
            c:line(395, 122, 395, 321, c.p.line)
            c:line(24, 339, 776, 339, c.p.line)
            if motor then
                average(c, 24, 366, 224)
                if c.cfg.showAirspeed == true then
                    stat(c, 277, 366, 220, "AIRSPEED (IAS)", converted(c.data.airspeed, c.speedFactor), c.speedUnit)
                else maximum(c, 277, 366, 220) end
                battery(c, 531, 354, 245, 95)
            else
                average(c, 24, 373, 240); maximum(c, 294, 373, 205)
                graph(c, 526, 354, 250, 95, "altitude")
            end
        end
    end
    -- Optional controller hook: prepare bounded history geometry after a history
    -- update, outside paint. No LCD drawing or telemetry access occurs here.
    function M.prepare(widget, width, height)
        if type(widget) ~= "table" or widget.destroyed then return end
        local cfg = type(widget.cfg) == "table" and widget.cfg or {}
        local motor, photo, style = cfg.modelType == 2, cfg.imageMode ~= 3, cfg.style
        if style == 2 or (style == 4 and (photo or motor)) or (style ~= 3 and photo and motor) then return end
        width, height = width or widget._soarRenderWidth, height or widget._soarRenderHeight
        if not finite(width) or not finite(height) or width < 1 or height < 1 then
            local kind = style == 3 and cfg.historyKind == 2 and "vario" or "altitude"
            local factor = cfg.unitMode == 2 and (kind == "vario" and 196.8504 or 3.28084) or 1
            historyInput(widget, kind, factor, historySpan(cfg), 100)
            return
        end
        -- This context needs no palette, fonts or LCD API. In particular RGB,
        -- getWindowSize and getTextSize are never called from the wakeup hook.
        local c = widget._soarPrepareContext
        if not c then c = {}; widget._soarPrepareContext = c end
        c.widget, c.cfg, c.data, c.width, c.height = widget, cfg, widget.data or {}, floor(width), floor(height)
        c.sx, c.sy, c.prepareOnly, c.imperial = c.width / 800, c.height / 480, true, cfg.unitMode == 2
        c.altFactor, c.varioFactor = cfg.unitMode == 2 and 3.28084 or 1, cfg.unitMode == 2 and 196.8504 or 1
        c.altUnit, c.varioUnit = cfg.unitMode == 2 and "ft" or "m", cfg.unitMode == 2 and "ft/min" or "m/s"
        if style == 3 then
            if photo then graph(c, 24, 313, motor and 548 or 752, 136)
            elseif motor then graph(c, 24, 265, 752, 136)
            else graph(c, 24, 265, 752, 184, c.cfg.historyKind == 1 and "altitude" or "vario") end
        elseif style == 4 then
            if not photo and not motor then graph(c, 526, 354, 250, 95, "altitude") end
        elseif style ~= 2 then
            if photo and not motor then graph(c, 24,355,752,110, "altitude")
            elseif not photo and motor then graph(c, 24,355,360,110, "altitude")
            elseif not photo then graph(c, 24,355,752,110, "altitude") end
        end
    end
    function M.paint(widget)
        if type(widget) ~= "table" or widget.destroyed then return end
        local ok, width, height = native("getWindowSize")
        if not ok or not finite(width) or not finite(height) or width < 1 or height < 1 then return end
        widget._soarRenderWidth, widget._soarRenderHeight = math.floor(width), math.floor(height)
        local c = context(widget, math.floor(width), math.floor(height))
        local motor, photo = c.cfg.modelType == 2, c.cfg.imageMode ~= 3
        c:rect(0, 0, 800, 480, c.p.bg)
        header(c, motor)
        if c.cfg.style == 2 then classic(c, motor, photo)
        elseif c.cfg.style == 3 then thermal(c, motor, photo)
        elseif c.cfg.style == 4 then daylight(c, motor, photo)
        else deck(c, motor, photo) end
        footer(c)
    end

    local originalPrepare=M.prepare
    local function prepareDial(widget,width,height)
        local cfg=widget.cfg or {}
        local c={width=width,height=height,sx=width/800,sy=height/480,small=width<600,imperial=cfg.unitMode==2}
        local static={}
        local maximum=finite(cfg.varioScale) and clamp(cfg.varioScale,0.5,20) or 5
        local function add(cx,cy,r,kind)
            local max=kind=="vario" and maximum or kind=="airspeed" and 160 or 1000
            local factor=cfg.unitMode==2 and(kind=="vario" and 196.8504 or kind=="airspeed" and 0.621371 or 3.28084)or 1
            static[dialStaticKey(c,cx,cy,r,kind,max,factor)]=staticDial(c,cx,cy,r,kind=="vario",max,factor)
        end
        local motor,photo=cfg.modelType==2,cfg.imageMode~=3
        if photo then add(590,motor and 250 or 252,motor and 135 or 143,"vario")
        elseif cfg.showAirspeed==true then
            if motor then add(166,253,129,"vario");add(650,248,117,"airspeed")
            else add(149,254,116,"airspeed");add(400,251,133,"vario");add(655,254,116,"altitude") end
        else add(586,254,140,"vario") end
        return static
    end
    -- PRIVATE synchronous finite projection preparation. Native ETHOS may
    -- preempt/resume wakeup; every temporary and cache belongs to this instance.
    -- Each source history scan remains bounded to the newest 600 rows/100 bins.
    -- Live data/timers never participate in cache matching or get captured here.
    local PREPARE_KEYS={"style","modelType","imageMode","unitMode","varioScale","historySeconds","historyKind","altitudeMode","showAirspeed"}
    local function configSnapshot(widget)
        local result={}
        for i=1,#PREPARE_KEYS do local k=PREPARE_KEYS[i];result[k]=(widget.cfg or {})[k] end
        return result
    end
    local function configMatches(cfg,widget)
        if widget.destroyed then return false end
        for i=1,#PREPARE_KEYS do local k=PREPARE_KEYS[i];if cfg[k]~=(widget.cfg or {})[k]then return false end end
        return true
    end
    local function graphProfile(cfg)
        local motor,photo,style=cfg.modelType==2,cfg.imageMode~=3,cfg.style
        if style==2 or(style==4 and(photo or motor))or(style~=3 and photo and motor)then return nil end
        if style==3 then
            if photo then return 24,313,motor and 548 or 752,136 end
            if motor then return 24,265,752,136 end
            return 24,265,752,184,cfg.historyKind==1 and "altitude" or "vario"
        elseif style==4 then return 526,354,250,95,"altitude"
        elseif photo then return 24,355,752,110,"altitude"
        elseif motor then return 24,355,360,110,"altitude"
        else return 24,355,752,110,"altitude" end
    end
    local function projection(widget,cfg,width,height,prior,seed,label)
        local x,y,w,h,requestedKind=graphProfile(cfg)
        if not x then return nil end
        local kind=requestedKind or(cfg.historyKind==2 and "vario" or "altitude")
        local factor=cfg.unitMode==2 and(kind=="vario" and 196.8504 or 3.28084)or 1
        local span=historySpan(cfg)
        if not(seed and historyMatches(seed,widget,kind,factor,span,seed.count))then
            seed=prior and prior.input
            if not(seed and historyMatches(seed,widget,kind,factor,span,seed.count))then seed=nil end
        end
        local proxy={cfg=cfg,data={altitudeLabel=label},history=widget.history,historyRevision=widget.historyRevision,
            _soarGraphInput=seed,_soarGraphCache=prior}
        originalPrepare(proxy,width,height)
        local prepared=proxy._soarGraphCache
        if not prepared then return nil end
        -- Check the actual live instance after any wakeup preemption. A mixed
        -- configuration/history cannot become a published completed projection.
        if not configMatches(cfg,widget)or(widget.data or {}).altitudeLabel~=label
            or not historyMatches(prepared.input,widget,kind,factor,span,prepared.input.count)then return nil end
        return prepared
    end
    local function prepareViewports(widget,width,height)
        local known=finite(width)and finite(height)and width>0 and height>0
        local w,h=known and floor(width)or 800,known and floor(height)or 480
        -- Once paint has reported the real window, only that viewport is prepared.
        -- Before that, both design sizes are kept ready for the first frame.
        if known then return w,h,w,h end
        local sw,sh=w==480 and h==320 and 800 or 480,w==480 and h==320 and 480 or 320
        return w,h,sw,sh
    end
    function M.prepare(widget,width,height)
        if type(widget)~="table"then return end
        if widget.destroyed then M.destroy(widget);return end
        local cfg=configSnapshot(widget)
        width,height=width or widget._soarRenderWidth,height or widget._soarRenderHeight
        local w,h,sw,sh=prepareViewports(widget,width,height)
        if cfg.style==2 then
            local scale=finite(cfg.varioScale)and clamp(cfg.varioScale,0.5,20)or 5
            local key=table.concat({cfg.modelType or 1,cfg.imageMode or 1,cfg.unitMode or 1,
                cfg.showAirspeed==true and 1 or 0,scale,w,h,sw,sh},"/")
            if widget._soarDialKey~=key then
                local a=prepareDial({cfg=cfg},w,h)
                if sw~=w or sh~=h then
                    local b=prepareDial({cfg=cfg},sw,sh)
                    for k,v in pairs(b)do a[k]=v end
                end
                if configMatches(cfg,widget)then widget._soarDialGeometry,widget._soarDialKey=a,key end
            end
            widget._soarGraphProjections=nil;return
        end
        widget._soarDialGeometry,widget._soarDialKey=nil,nil
        if not graphProfile(cfg)then widget._soarGraphProjections=nil;return end
        local prior=widget._soarGraphProjections or{}
        local first,second=w.."/"..h,sw.."/"..sh
        local label=(widget.data or{}).altitudeLabel
        local a=projection(widget,cfg,w,h,prior[first],widget._soarGraphInput,label)
        if not a then return end
        local b=second==first and a or projection(widget,cfg,sw,sh,prior[second],a.input,label)
        if not b then return end
        -- Both exact viewports publish together only after the full finite job.
        -- Paint still rechecks actual window/config/history before using either.
        if configMatches(cfg,widget)and(widget.data or{}).altitudeLabel==label
            and historyMatches(a.input,widget,a.input.kind,a.input.factor,a.input.span,a.input.count)
            and historyMatches(b.input,widget,b.input.kind,b.input.factor,b.input.span,b.input.count)then
            widget._soarGraphProjections={[first]=a,[second]=b}
            widget._soarGraphInput,widget._soarGraphCache=a.input,a
        end
    end

    -- PRIVATE complete finite plans. Recording is a property of one explicit
    -- private Context, never a native/global interceptor. Live fields are frozen
    -- only for the completed preparation; paint rejects every changed field.
    local PLAN_CFG={"batteryReserve","cellCount","style","modelType","imageMode","unitMode","showAirspeed","showGroundspeed","altitudeMode","varioScale","avgSeconds","historyKind","historySeconds","daylight","modelName"}
    local PLAN_DATA={"motorKnown","modelName","altitude","altitudeLabel","vario","average","maxAltitude","gain","flightTime","motorTime","motorActive","motorReady","rxVoltage","rxLow","txVoltage","rf","rfUnit","airspeed","groundspeed","live","preview","derived","message","audioMode"}
    local PLAN_BATTERY={"percent","remaining","voltage","cellMin","method","status","counterReset","reason","band","accepted"}
    local PLAN_COLORS={}
    for _,key in ipairs({"bg","fg","muted","line","grid","track","climb","green","yellow","orange","red","motor"})do PLAN_COLORS[key]=key end
    local function same(a,b)return a==b or(type(a)=="number"and type(b)=="number"and a~=a and b~=b)end
    local function copyFields(source,keys)
        local target={}
        for i=1,#keys do local key=keys[i];target[key]=source[key]end
        return target
    end
    local function matchFields(a,b,keys)
        for i=1,#keys do local key=keys[i];local av,bv=a[key],b[key];if av~=bv and not same(av,bv)then return false end end
        return true
    end
    local function renderSnapshot(widget)
        local cfg=type(widget.cfg)=="table"and widget.cfg or EMPTY_HISTORY
        local data=type(widget.data)=="table"and widget.data or EMPTY_HISTORY
        local history=type(widget.history)=="table"and widget.history or EMPTY_HISTORY
        local tail=type(history[#history])=="table"and history[#history]or EMPTY_HISTORY
        local frozenData=copyFields(data,PLAN_DATA)
        frozenData.battery=copyFields(type(data.battery)=="table"and data.battery or EMPTY_HISTORY,PLAN_BATTERY)
        return{cfg=copyFields(cfg,PLAN_CFG),data=frozenData,history=history,length=#history,revision=widget.historyRevision,
            time=tail.x,altitude=tail.altitude,vario=tail.vario,motor=tail.motor,
            bitmap=setmetatable({widget.bitmap},{__mode="v"}),bitmapWidth=widget.bitmapWidth,bitmapHeight=widget.bitmapHeight,imageError=widget.imageError}
    end
    local function renderMatches(snapshot,widget)
        if widget.destroyed then return false end
        local cfg=type(widget.cfg)=="table"and widget.cfg or EMPTY_HISTORY
        local data=type(widget.data)=="table"and widget.data or EMPTY_HISTORY
        local history=type(widget.history)=="table"and widget.history or EMPTY_HISTORY
        local tail=type(history[#history])=="table"and history[#history]or EMPTY_HISTORY
        return matchFields(snapshot.cfg,cfg,PLAN_CFG)and matchFields(snapshot.data,data,PLAN_DATA)
            and matchFields(snapshot.data.battery,type(data.battery)=="table"and data.battery or EMPTY_HISTORY,PLAN_BATTERY)
            and snapshot.history==history and snapshot.length==#history and snapshot.revision==widget.historyRevision
            and same(snapshot.time,tail.x)and same(snapshot.altitude,tail.altitude)and same(snapshot.vario,tail.vario)and same(snapshot.motor,tail.motor)
            and snapshot.bitmap[1]==widget.bitmap and snapshot.bitmapWidth==widget.bitmapWidth and snapshot.bitmapHeight==widget.bitmapHeight and snapshot.imageError==widget.imageError
    end
    local function append(plan,count)
        plan.lastPrimitiveAt=nil
        plan.count=plan.count+1
        assert(plan.count<=512,"Prepared drawing plan exceeds512 operations")
        local at=plan.n+1;plan.n=plan.n+count
        return plan.ops,at
    end
    recordPrimitive=function(c,kind,color,x1,y1,x2,y2)
        local plan=c.recordPlan
        local ops,previous=plan.ops,plan.lastPrimitiveAt
        if previous and ops[previous+1]==color and(ops[previous]==kind or ops[previous]==kind+6)then
            -- Logical drawing commands retain the original512 cap. A batch is
            -- just fewer Lua dispatches; every original native primitive runs.
            plan.count=plan.count+1
            assert(plan.count<=512,"Prepared drawing plan exceeds512 operations")
            local at
            if ops[previous]==kind then
                -- Keep isolated primitives at their original6 slots; the first
                -- adjacent match becomes a3-slot header plus four coords each.
                ops[previous+6]=ops[previous+5];ops[previous+5]=ops[previous+4]
                ops[previous+4]=ops[previous+3];ops[previous+3]=ops[previous+2]
                ops[previous],ops[previous+2]=kind+6,2
                at=plan.n+2;plan.n=plan.n+5
            else
                ops[previous+2]=ops[previous+2]+1
                at=plan.n+1;plan.n=plan.n+4
            end
            ops[at],ops[at+1],ops[at+2],ops[at+3]=x1,y1,x2,y2
        else
            local at;ops,at=append(plan,6)
            ops[at],ops[at+1],ops[at+2],ops[at+3],ops[at+4],ops[at+5]=kind,color,x1,y1,x2,y2
            plan.lastPrimitiveAt=at
        end
    end
    local function preparedTextSpec(c,x,y,value,w,h,color,align,small,geometry)
        if geometry then
            return {geometry[1],geometry[2],geometry[3],geometry[4],geometry[5],geometry[6],color,align or false,small==true}
        end
        value=clean(value)
        local pw,ph=math.max(0,floor(w*c.sx)),math.max(0,floor(h*c.sy))
        if pw<3 or ph<1 or value==""then return end
        return {value,pw,ph,pw.."|"..ph.."|"..(small and 1 or 0).."|"..value,x*c.sx,y*c.sy,color,align or false,small==true}
    end
    recordText=function(c,x,y,value,w,h,color,align,small,geometry)
        local spec=preparedTextSpec(c,x,y,value,w,h,color,align,small,geometry)
        if not spec then return 0,0 end
        local plan=c.recordPlan
        local prior=plan.prior
        local old=prior and prior.ops[plan.n+2]
        if type(old)=="table"and prior.ops[plan.n+1]==3 and old[1]==spec[1]and old[2]==spec[2]and old[3]==spec[3]
            and old[5]==spec[5]and old[6]==spec[6]and old[8]==spec[8]and old[9]==spec[9]then
            for i=10,18 do spec[i]=old[i]end
        end
        local ops,at=append(plan,2);ops[at],ops[at+1]=3,spec
        return 0,0
    end
    recordCircle=function(c,x,y,radius,color,filled)
        local ops,at=append(c.recordPlan,6)
        ops[at],ops[at+1],ops[at+2],ops[at+3],ops[at+4],ops[at+5]=4,x,y,radius,color,filled==true
    end
    recordImage=function(c,x,y,w,h)
        local ops,at=append(c.recordPlan,5)
        ops[at],ops[at+1],ops[at+2],ops[at+3],ops[at+4]=5,x,y,w,h
    end
    recordGraph=function(c,x,y,w,h,kind)
        -- No native metrics are read here. Static graph labels and pixel
        -- primitives are already projected; only metric-dependent axis layout
        -- remains in paint. Existing projection arrays are shared, not copied.
        local plan=c.recordPlan
        c.recordPlan,c.prepareOnly=nil,true
        graph(c,x,y,w,h,kind)
        c.recordPlan,c.prepareOnly=plan,false
        local prepared=c.widget._soarGraphCache
        local prior=plan.prior
        local old=prior and prior.ops[plan.n+2]
        local spec
        if prior and prior.ops[plan.n+1]==6 and type(old)=="table"and old.prepared==prepared then spec=old
        else
            local resolved=kind or(c.cfg.historyKind==2 and"vario"or"altitude")
            local unit=resolved=="vario"and c.varioUnit or c.altUnit
            local span=historySpan(c.cfg)
            local px,py,pw,ph=prepared.px,prepared.py,prepared.pw,prepared.ph
            local unitY=py+ph+7
            spec={prepared=prepared,axes={},unitY=unitY,bottomBase=prepared.axes[1][1]}
            -- Altitude trace primitives are defined as climb-colored. A vario
            -- projection may also be uniform; prove that using its immutable
            -- projected rows here, never by skipping per-point color semantics.
            local trace=prepared.trace
            local tone=resolved=="altitude"and"climb"or(trace[1]and trace[1][5])
            if resolved~="altitude"then for i=2,#trace do if trace[i][5]~=tone then tone=nil;break end end end
            spec.traceColor=tone
            spec.title=preparedTextSpec(c,x,y,prepared.title,w,17,"muted",nil,true)
            for i=1,#prepared.axes do local axis=prepared.axes[i]
                spec.axes[i]=preparedTextSpec(c,x,axis[1],axis[2],36,17,"muted","right",true)
            end
            if not prepared.hasValue then spec.empty=preparedTextSpec(c,px,py+ph/2-10,"NO HISTORY",pw,21,"muted","center",true)end
            spec.unit=preparedTextSpec(c,x,unitY,unit,36,17,"muted",nil,true)
            spec.span=preparedTextSpec(c,px,unitY,"-"..number(span,0).." s",90,17,"muted",nil,true)
            spec.zero=preparedTextSpec(c,px+pw-70,unitY,"0 s",70,17,"muted","right",true)
        end
        local ops,at=append(plan,2);ops[at],ops[at+1]=6,spec
    end
    local function buildRenderPlan(widget,snapshot,width,height,prior)
        local cfg,data=snapshot.cfg,snapshot.data
        local plan={ops={},n=0,count=0,width=width,height=height,prior=prior}
        local proxy={cfg=cfg,data=data,history=snapshot.history,historyRevision=snapshot.revision,
            _soarDialGeometry=widget._soarDialGeometry,_soarGraphProjections=widget._soarGraphProjections,
            _soarGraphInput=widget._soarGraphInput,_soarGraphCache=widget._soarGraphCache}
        local c=setmetatable({widget=proxy,cfg=cfg,data=data,width=width,height=height,sx=width/800,sy=height/480,
            small=width<600,imperial=cfg.unitMode==2,p=PLAN_COLORS,recordPlan=plan,lastFont=nil,lastColor=nil},Context)
        c.altFactor,c.varioFactor,c.speedFactor=c.imperial and 3.28084 or 1,c.imperial and 196.8504 or 1,c.imperial and 0.621371 or 1
        c.altUnit,c.varioUnit,c.speedUnit=c.imperial and"ft"or"m",c.imperial and"ft/min"or"m/s",c.imperial and"mph"or"km/h"
        local motor,photo=cfg.modelType==2,cfg.imageMode~=3
        c:rect(0,0,800,480,c.p.bg);header(c,motor)
        if cfg.style==2 then classic(c,motor,photo)
        elseif cfg.style==3 then thermal(c,motor,photo)
        elseif cfg.style==4 then daylight(c,motor,photo)
        else deck(c,motor,photo)end
        footer(c);plan.prior=nil
        return plan
    end
    local geometryPrepare=M.prepare
    function M.prepare(widget,width,height)
        if type(widget)~="table"then return end
        if widget.destroyed then M.destroy(widget);return end
        settleTextFits(widget)
        geometryPrepare(widget,width,height)
        if widget.destroyed then M.destroy(widget);return end
        width,height=width or widget._soarRenderWidth,height or widget._soarRenderHeight
        local initial=not(finite(width)and finite(height)and width>0 and height>0)
        local w,h,sw,sh=prepareViewports(widget,width,height)
        local first,second=w.."/"..h,sw.."/"..sh
        local prior=widget._soarRenderPlans
        if prior and prior[first]and prior[second]and prior.initial==initial
            and(not initial or prior["784/316"])and renderMatches(prior.snapshot,widget)then return end
        local snapshot=renderSnapshot(widget)
        local a=buildRenderPlan(widget,snapshot,w,h,prior and prior[first])
        local b=second==first and a or buildRenderPlan(widget,snapshot,sw,sh,prior and prior[second])
        -- The third INITIAL plan covers the ordinary Home window actually
        -- observed on ETHOS/X20 in this project. Once paint reports its actual
        -- window, retain only that exact viewport plus the compact design view.
        -- Other windows always use the correct measured fallback.
        local home=initial and buildRenderPlan(widget,snapshot,784,316,prior and prior["784/316"])or nil
        if renderMatches(snapshot,widget)then
            widget._soarRenderPlans={snapshot=snapshot,initial=initial,primary=a,[first]=a,[second]=b}
            if home then widget._soarRenderPlans["784/316"]=home end
        elseif widget.destroyed then M.destroy(widget)end
    end
    -- A borrowed cache payload references only a flat text spec: never its
    -- parent plan, widget, graph/history or bitmap. Normalize before replacing
    -- plans so obsolete specs cannot add retained fields to the128-entry cache.
    settleTextFits=function(widget)
        local cache=widget._soarTextCache
        if not cache or not cache.entries or not cache.keys then return end
        local entries,keys=cache.entries,cache.keys
        for i=1,#keys do
            local key=keys[i];local fit=entries[key]
            if fit and fit[1]~=nil then entries[key]={font=fit[10],value=fit[13],w=fit[17],h=fit[18]}end
        end
    end
    -- Bind the current native functions and fixed frame values once per real
    -- paint. These two closures are frame-local and never stored on a widget.
    -- All native metrics, font selection and truncation still happen in paint.
    local function textDrawer(c)
        local api,cache=c.api,c.cache
        local fontFn,colorFn,textFn,metricFn=api.font,api.color,api.drawText,api.getTextSize
        local entries,keys,heights,starts=cache.entries,cache.keys,cache.heights,cache.starts
        local fontList,smallFonts,p,width,height=c.fontList,c.smallFonts,c.p,c.width,c.height
        local protected=pcall
        local function measured(value)
            local ok,w,h
            if metricFn then ok,w,h=protected(metricFn,value)end
            if ok and type(w)=="number"and type(h)=="number"and w>=0 and w<huge and h>0 and h<huge then
                if c.lastFont~=nil then heights[c.lastFont]=h end
                return w,h,true
            end
            return #value*7,14,false
        end
        return function(spec)
            local tone=p[spec[7]]
            if spec[10]~=nil and spec[14]==fontList then
                local font=spec[10]
                if c.lastFont~=font then if fontFn then fontFn(font)end;c.lastFont=font end
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                if textFn then textFn(spec[11],spec[12],spec[13],LEFT or 0)end
                return
            end
            local value,pw,ph=spec[1],spec[2],spec[3]
            if pw<3 or ph<1 or value==""then return end
            local key=spec[4]
            local fitted=entries[key]
            local selected,tw,th
            if fitted then
                if fitted[1]~=nil then selected,value,tw,th=fitted[10],fitted[13],fitted[17],fitted[18]
                else selected,value,tw,th=fitted.font,fitted.value,fitted.w,fitted.h end
            else
                local candidates=spec[9]and smallFonts or fontList
                local indices=starts[spec[9]and 2 or 1]
                local index,last=indices[ph]or 1,#candidates
                while index<last and heights[candidates[index]]and heights[candidates[index]]>ph do index=index+1 end
                indices[ph]=index
                while index<=last do
                    local font=candidates[index]
                    local knownHeight=heights[font]
                    if not knownHeight or knownHeight<=ph or index==last then
                        if c.lastFont~=font then if fontFn then fontFn(font)end;c.lastFont=font end
                        local ok
                        if metricFn then ok,tw,th=protected(metricFn,value)end
                        if ok and type(tw)=="number"and type(th)=="number"and tw>=0 and tw<huge and th>0 and th<huge then heights[font]=th
                        else tw,th=#value*7,14 end
                        selected=font
                        if tw<=pw and th<=ph then break end
                    end
                    index=index+1
                end
                if tw>pw then
                    local suffix="..."
                    local suffixWidth,suffixHeight,suffixValid=measured(suffix)
                    local bestWidth,bestHeight,bestValid
                    if suffixWidth>pw then value=""
                    else
                        local low,high,best=0,#value,""
                        while low<=high do
                            local middle=floor((low+high)/2)
                            local test=prefix(value,middle)..suffix
                            local testWidth,testHeight,testValid
                            -- The native font is unchanged throughout ONE
                            -- search. Reuse only successful metrics already
                            -- measured for its identical suffix/candidate.
                            if test==suffix and suffixValid then testWidth,testHeight,testValid=suffixWidth,suffixHeight,true
                            else testWidth,testHeight,testValid=measured(test)end
                            if testWidth<=pw then best= test;bestWidth,bestHeight,bestValid=testWidth,testHeight,testValid;low=middle+1
                            else high=middle-1 end
                        end
                        value=best
                    end
                    if bestValid then tw,th=bestWidth,bestHeight
                    else tw,th=measured(value)end
                end
                -- Reuse this existing flat spec instead of allocating an
                -- additional fitted table during the first cold frame.
                spec[10],spec[13],spec[17],spec[18]=selected,value,tw,th
                local cursor=cache.cursor%128+1;cache.cursor=cursor
                local old=keys[cursor];if old then entries[old]=nil end
                keys[cursor]=key
                entries[key]=spec
            end
            if value==""or th>height then return end
            local px,align=spec[5],spec[8]
            if align=="right"then px=px+pw-tw elseif align=="center"then px=px+(pw-tw)/2 end
            local xmax=width-tw;if xmax<0 then xmax=0 end
            px=floor(px+0.5);if px<0 then px=0 elseif px>xmax then px=xmax end
            local py=floor(spec[6]+0.5);local ymax=height-th
            if py<0 then py=0 elseif py>ymax then py=ymax end
            if c.lastFont~=selected then if fontFn then fontFn(selected)end;c.lastFont=selected end
            if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
            if textFn then textFn(px,py,value,LEFT or 0)end
            spec[10],spec[11],spec[12],spec[13],spec[17],spec[18]=selected,px,py,value,tw,th
            spec[14]=fontList
        end
    end
    local function preparedGraph(c,spec,drawText)
        local prepared,api,p=spec.prepared,c.api,c.p
        local colorFn,rectFn,lineFn=api.color,api.drawFilledRectangle,api.drawLine
        local protected=pcall
        if spec.title then drawText(spec.title)end
        local tone=p.motor
        if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
        local bands=prepared.bands
        if rectFn then for i=1,#bands do local r=bands[i];rectFn(r[1],r[2],r[3],r[4])end end
        tone=p.grid
        if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
        local grid=prepared.grid
        if lineFn then for i=1,#grid do local l=grid[i];lineFn(l[1],l[2],l[3],l[4])end end
        if prepared.zero then
            tone=p.line
            if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
            local l=prepared.zero[1];if lineFn then lineFn(l[1],l[2],l[3],l[4])end
        end
        local axisHeight=c.cache.heights[c.smallFonts[#c.smallFonts]]or 14
        local compactAxes=prepared.ph*c.sy<3*(axisHeight+2)
        local axes=spec.axes
        for i=1,#axes do
            if not compactAxes or i==1 or i==#axes then
                local axis=axes[i]
                if axis then
                    if i==1 then
                        local y=spec.bottomBase
                        if(spec.unitY-y)*c.sy<axisHeight then y=spec.unitY-(axisHeight+2)/c.sy end
                        local py=y*(c.graphSy or c.sy)
                        if axis[6]~=py then axis[6],axis[14]=py,nil end
                    end
                    drawText(axis)
                end
            end
        end
        local trace=prepared.trace
        if spec.traceColor then
            if #trace>0 then
                tone=p[spec.traceColor]
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                if lineFn then for i=1,#trace do local l=trace[i];lineFn(l[1],l[2],l[3],l[4])end end
            end
        else
            for i=1,#trace do local l=trace[i]
                tone=p[l[5]]
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                if lineFn then lineFn(l[1],l[2],l[3],l[4])end
            end
        end
        if spec.empty then drawText(spec.empty)end
        if spec.unit then drawText(spec.unit)end
        if spec.span then drawText(spec.span)end
        if spec.zero then drawText(spec.zero)end
    end
    local function replay(c,plan)
        local ops,i,n=plan.ops,1,plan.n
        local api,p=c.api,c.p
        local colorFn,rectFn,lineFn=api.color,api.drawFilledRectangle,api.drawLine
        local protected=pcall
        local drawText=textDrawer(c)
        if c.transitionX then
            local actualText=drawText
            drawText=function(spec)
                local pw,ph=floor(spec[2]*c.transitionX),floor(spec[3]*c.transitionY)
                -- A fit already measured in the identical native font remains
                -- valid when it fits the new box. Reposition it for this one
                -- transitional frame; normal preparation restores optimal size.
                local tw,th=spec[17],spec[18]
                if spec[10]~=nil and spec[14]==c.fontList and tw<=pw and th<=ph then
                    local x,y=spec[5]*c.transitionX,spec[6]*c.transitionY
                    if spec[8]=="right"then x=x+pw-tw elseif spec[8]=="center"then x=x+(pw-tw)/2 end
                    x=clamp(floor(x+0.5),0,c.width-tw);y=clamp(floor(y+0.5),0,c.height-th)
                    local font,tone=spec[10],p[spec[7]]
                    if c.lastFont~=font then if api.font then api.font(font)end;c.lastFont=font end
                    if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                    if api.drawText then api.drawText(x,y,spec[13],LEFT or 0)end
                    return
                end
                -- The published spec's fitted font/position belong to its old
                -- viewport. Fit a flat temporary spec against actual metrics;
                -- the bounded text cache still reuses identical new-size fits.
                actualText({spec[1],pw,ph,pw.."|"..ph.."|"..(spec[9]and 1 or 0).."|"..spec[1],
                    spec[5]*c.transitionX,spec[6]*c.transitionY,spec[7],spec[8],spec[9]})
            end
        end
        while i<=n do
            local kind=ops[i]
            if kind==1 then
                local tone=p[ops[i+1]]
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                if rectFn then rectFn(ops[i+2],ops[i+3],ops[i+4],ops[i+5])end
                i=i+6
            elseif kind==2 then
                local tone=p[ops[i+1]]
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                if lineFn then lineFn(ops[i+2],ops[i+3],ops[i+4],ops[i+5])end
                i=i+6
            elseif kind==7 or kind==8 then
                local tone=p[ops[i+1]]
                if c.lastColor~=tone then if colorFn then colorFn(tone)end;c.lastColor=tone end
                local fn;if kind==7 then fn=rectFn else fn=lineFn end
                local finish=i+3+4*ops[i+2]
                if fn then for at=i+3,finish-1,4 do fn(ops[at],ops[at+1],ops[at+2],ops[at+3])end end
                i=finish
            elseif kind==3 then drawText(ops[i+1]);i=i+2
            elseif kind==4 then
                local projected=c.api;c.api=c.actualApi or projected
                c:circle(ops[i+1],ops[i+2],ops[i+3],p[ops[i+4]],ops[i+5]);c.api=projected;i=i+6
            elseif kind==5 then
                local projected=c.api;c.api=c.actualApi or projected
                modelImage(c,ops[i+1],ops[i+2],ops[i+3],ops[i+4]);c.api=projected;i=i+5
            elseif kind==6 then
                preparedGraph(c,ops[i+1],drawText);i=i+2
            else error("Invalid prepared drawing operation")end
        end
    end
    -- A complete plan is the presentation boundary: publishing a new one in
    -- wakeup replaces all readings/layout/history together. Paint can run
    -- between polling and that publication, including while ETHOS opens focus
    -- or power/telemetry dialogs. Keep presenting the last complete frame then.
    -- A previously unseen viewport projects only its bounded drawing commands;
    -- it never scans history, polls a source or rebuilds layout during paint.
    local function presentedContext(widget,plans,plan,width,height)
        local snapshot=plans.snapshot
        local frame=widget._soarRenderFrame
        if not frame then frame={};widget._soarRenderFrame=frame end
        frame.cfg,frame.data=snapshot.cfg,snapshot.data
        frame.bitmap,frame.bitmapWidth,frame.bitmapHeight=snapshot.bitmap[1],snapshot.bitmapWidth,snapshot.bitmapHeight
        frame.imageError=snapshot.imageError
        frame._soarTextCache,frame._soarRenderContext=widget._soarTextCache,widget._soarRenderContext
        local c=context(frame,width,height)
        widget._soarTextCache,widget._soarRenderContext=frame._soarTextCache,frame._soarRenderContext
        c.transitionX,c.transitionY,c.graphSy,c.actualApi=nil,nil,nil,nil
        if plan.width~=width or plan.height~=height then
            local sx,sy=width/plan.width,height/plan.height
            local actual=c.api
            local projected={}
            for k,v in pairs(actual)do projected[k]=v end
            local xmax,ymax=width-1,height-1
            if actual.drawLine then
                projected.drawLine=function(x1,y1,x2,y2)
                    x1,y1,x2,y2=floor(x1*sx+0.5),floor(y1*sy+0.5),floor(x2*sx+0.5),floor(y2*sy+0.5)
                    if x1<0 then x1=0 elseif x1>xmax then x1=xmax end
                    if x2<0 then x2=0 elseif x2>xmax then x2=xmax end
                    if y1<0 then y1=0 elseif y1>ymax then y1=ymax end
                    if y2<0 then y2=0 elseif y2>ymax then y2=ymax end
                    actual.drawLine(x1,y1,x2,y2)
                end
            end
            if actual.drawFilledRectangle then
                projected.drawFilledRectangle=function(x,y,w,h)
                    local x1,y1=floor(x*sx+0.5),floor(y*sy+0.5)
                    local x2,y2=floor((x+w)*sx+0.5),floor((y+h)*sy+0.5)
                    if x1<0 then x1=0 elseif x1>width then x1=width end
                    if x2<0 then x2=0 elseif x2>width then x2=width end
                    if y1<0 then y1=0 elseif y1>height then y1=height end
                    if y2<0 then y2=0 elseif y2>height then y2=height end
                    if x2>x1 and y2>y1 then actual.drawFilledRectangle(x1,y1,x2-x1,y2-y1)end
                end
            end
            c.api,c.actualApi=projected,actual
            c.transitionX,c.transitionY,c.graphSy=sx,sy,plan.height/480
        end
        return c
    end
    -- Only a cold start without a published frame needs a bounded placeholder.
    -- Once prepared, focus/configuration transitions retain a complete frame.
    local function pendingLine(api,text,y,width,height,tone)
        local tw,th=#text*7,14
        if api.getTextSize then
            local w,h=api.getTextSize(text)
            if finite(w)and finite(h)and w>=0 and h>0 then tw,th=w,h end
        end
        if tw>width-16 or th>height-y then return end
        if api.color then api.color(tone)end
        if api.drawText then api.drawText(8,y,text,LEFT or 0)end
    end
    local function pendingFrame(widget,width,height)
        local cfg=type(widget.cfg)=="table"and widget.cfg or{}
        local p=palette(cfg.style==4 or cfg.daylight==true)
        local api=resolveNative()
        if api.color then api.color(p.bg)end
        if api.drawFilledRectangle then api.drawFilledRectangle(0,0,width,height)end
        if width<16 or height<16 then return end
        if api.font then api.font(FONT_S or FONT_XS or FONT_M or FONT_STD or 0)end
        pendingLine(api,"SoarDeck",8,width,height,p.fg)
        pendingLine(api,"Loading instruments",32,width,height,p.muted)
    end
    local function flightTrace(c, points, elapsed, key, segment, factor, label, x, color)
        local y, w, h = 244, 362, 162
        local low, high
        for _, point in ipairs(points) do
            local value = point[key]
            if value then low, high = math.min(low or value,value), math.max(high or value,value) end
        end
        c:text(x, y-30, label, w, 23, c.p.fg, nil, true)
        c:line(x+57, y, x+w, y, c.p.line)
        c:line(x+57, y+h, x+w, y+h, c.p.line)
        if not low then
            c:text(x+57, y+65, "No data", w-57, 28, c.p.muted, "center", true)
            return
        end
        if high==low then low,high=low-1,high+1 end
        c:text(x,y,number(high*factor,1),54,22,c.p.muted,"right",true)
        c:text(x,y+h-22,number(low*factor,1),54,22,c.p.muted,"right",true)
        local previous, previousX, previousY
        for _, point in ipairs(points) do
            if point[key] then
                local px=x+60+(w-62)*point.time/math.max(1,elapsed)
                local py=y+h-2-(h-4)*(point[key]-low)/(high-low)
                if previous==point[segment] then c:line(previousX,previousY,px,py,color)
                else c:rect(px,py,2,2,color) end
                previous,previousX,previousY=point[segment],px,py
            else previous=nil end
        end
        c:text(x+58,y+h+3,"0:00",90,18,c.p.muted,nil,true)
        c:text(x+w-100,y+h+3,timer(elapsed),100,18,c.p.muted,"right",true)
    end

    function M.paintFlightLog(widget,width,height)
        local s=SoarFlightLog.get(widget)
        local f=s.flight
        local c=context(widget,width,height)
        c.transitionX,c.transitionY,c.graphSy,c.actualApi=nil,nil,nil,nil
        local p=c.p
        c:rect(0,0,800,480,p.bg)
        c:text(24,12,"FLIGHT LOG",320,35,p.fg)
        c:text(24,54,c.data.modelName,400,25,p.muted,nil,true)
        c:text(565,12,"FLIGHTS  "..s.count,211,35,p.fg,"right")
        c:line(24,89,776,89,p.line)
        local last=s.last and (not f or not f.counted)
        if last then f=s.last end
        if not f then
            c:text(24,142,"No recorded flight",752,42,p.fg,"center")
            c:text(24,200,"Use the flight switch, widget menu or Automatic start.",752,28,p.muted,"center",true)
        else
            local state=last and "LAST FLIGHT" or f.running and "CURRENT FLIGHT" or "TELEMETRY PAUSED"
            c:text(24,99,state,305,24,p.yellow,nil,true)
            c:text(330,99,"FLIGHT  "..timer(f.duration),205,24,p.fg,"center",true)
            c:text(550,99,f.modelType==2 and "MOTOR  "..timer(f.motorTime) or "",226,24,p.fg,"right",true)
            local metrics={
                {"MAX ALT",number(f.maxAltitude and f.maxAltitude*c.altFactor,1).." "..c.altUnit},
                {"CLIMB / SINK",number(f.maxClimb and f.maxClimb*c.varioFactor,1,true).." / "..
                    number(f.maxSink and f.maxSink*c.varioFactor,1,true).." "..c.varioUnit},
                {"MAX AIR / GPS",number(f.maxAir and f.maxAir*c.speedFactor,0).." / "..
                    number(f.maxGround and f.maxGround*c.speedFactor,0).." "..c.speedUnit},
                {"MIN RF / RX",number(f.minRF,0)..(f.rfUnit or "").." / "..number(f.minRx,1).." V"},
            }
            for i, metric in ipairs(metrics) do
                local x=24+(i-1)*190
                c:text(x,135,metric[1],180,18,p.muted,nil,true)
                c:text(x,154,metric[2],180,26,p.fg)
            end
            if f.modelType==2 then
                c:text(24,182,"PACK MIN  "..number(f.minPack,2).." V    /    CURRENT MAX  "..
                    number(f.maxCurrent,1).." A    /    USED  "..number(f.consumed,0).." mAh",752,22,p.muted,nil,true)
            end
            flightTrace(c,f.points,f.elapsed,"altitude","altitudeSegment",c.altFactor,"ALTITUDE ("..c.altUnit..")",24,p.climb)
            flightTrace(c,f.points,f.elapsed,"vario","varioSegment",c.varioFactor,"VARIO ("..c.varioUnit..")",414,p.yellow)
        end
        local status=s.error or (last and s.flight and ("New flight qualifying  "..timer(s.flight.duration))
            or f and not f.counted and ("Minimum  "..timer(f.minimum)) or "")
        if f and not s.error then status=status.."   LONGEST GLIDE  "..timer(f.bestGlide or 0) end
        c:line(24,433,776,433,p.line)
        c:text(24,442,status,530,26,s.error and p.red or p.muted,nil,true)
        c:text(560,442,"RTN  Dashboard",216,26,p.muted,"right",true)
    end

    function M.paint(widget)
        if type(widget)~="table"then return end
        if widget.destroyed then M.destroy(widget);return end
        local ok,width,height=native("getWindowSize")
        if not ok or not finite(width)or not finite(height)or width<1 or height<1 then return end
        width,height=floor(width),floor(height)
        widget._soarRenderWidth,widget._soarRenderHeight=width,height
        local plans=widget._soarRenderPlans
        local plan=plans and(plans[width.."/"..height]or plans.primary)
        if plan then
            replay(presentedContext(widget,plans,plan,width,height),plan)
        else pendingFrame(widget,width,height)end
    end

    return M
end)()

local SMART_WARN,SMART_CRITICAL=70,50
local DEFAULT_AUTO_HEIGHT=15
local RX_LIMIT=4.5
local DEFAULTS = {
    {"style",1,1,4},{"modelType",1,1,2},{"imageMode",1,1,3},{"imageName",""},
    {"unitMode",1,1,2},{"showAirspeed",false},{"showGroundspeed",false},
    {"altitudeMode",1,1,2},{"derivedVario",false},{"varioScale",5,1,20},
    {"damping",1.5,0,5},{"avgSeconds",20,1,60},{"historyKind",1,1,2},
    {"historySeconds",120,30,300},{"freshSeconds",3,1,10},
    {"chemistry",0,0,4},{"cellCount",0,0,16},{"capacityMah",0,0,100000},
    {"batteryMethod",1,1,4},{"endDelay",10,3,120},{"idleCurrentFloor",0.3,0.3,1.5},
    {"motorThreshold",0,-2048,2048},{"motorCurrent",2,0.1,100},
    {"heightAlarm",false},{"heightLimit",120,10,10000},{"batteryAlarm",true},
    {"batteryReserve",30,1,90},{"alertInterval",15,5,600},
    {"zeroReady",false},{"zeroOffset",0,-100000,100000},{"preview",false},
    {"timerMode",1,1,2},{"modelName",""},
    {"logEnabled",false},{"flightMinimum",60,10,3600},{"autoLogEnabled",false},{"autoLogDelay",5,0,120},
    {"motorMode",1,1,2},{"throttleLow",-1024,-2048,2048},{"throttleHigh",1024,-2048,2048},
    {"throttleGate",10,1,99},
    {"flightStart",1,1,3},
    {"smartWarn",SMART_WARN,2,100},{"smartCritical",SMART_CRITICAL,1,99},
    {"autoHeight",DEFAULT_AUTO_HEIGHT,1,200},{"autoDirection",1,1,3},
    {"rxAlarm",true},{"rxLimit",RX_LIMIT,3,10},
}
local SOURCE_DEFS = {
    {"altitudeSource","Altitude","altitude"},{"varioSource","VSpeed","vario"},
    {"rxSource","RX voltage","voltage"},{"txSource","TX voltage","voltage"},
    {"rfSource","Link / Rx VFR","rf"},{"airspeedSource","Pitot airspeed","speed"},
    {"groundspeedSource","GPS ground speed","speed"},{"timerSource","ETHOS timer","timer"},
    {"flightSource","Flight active switch","control"},{"motorSource","Motor active switch","control"},
    {"resetSource","Zero altitude switch","control"},{"voltageSource","Motor pack voltage","voltage"},
    {"currentSource","Motor current","current"},{"consumptionSource","Consumed mAh","capacity"},
    {"percentSource","Battery % source","percent"},{"cellMinSource","Lowest cell voltage","voltage"},
    {"throttleSource","Throttle source","control"},
}
local IMAGE_CACHE=setmetatable({},{__mode="v"})
local AUDIO_OWNER
local function normalise(cfg)
    for _,d in ipairs(DEFAULTS) do
        local v=cfg[d[1]]
        if type(v)~=type(d[2]) or (type(v)=="number" and not Soar.finite(v)) then v=d[2] end
        if d[3] then v=Soar.clamp(v,d[3],d[4]) end
        if type(v)=="string" then v=v:sub(1,256) end
        cfg[d[1]]=v
    end
    for _,key in ipairs({"style","modelType","imageMode","unitMode","altitudeMode","historyKind","chemistry","cellCount","capacityMah","batteryMethod","timerMode","motorMode","flightStart","autoHeight","autoDirection"}) do cfg[key]=math.floor(cfg[key]) end
    if cfg.capacityMah<100 then cfg.capacityMah=0 end
    cfg.rxLimit=math.floor(cfg.rxLimit*10+0.5)/10
    cfg.smartWarn=math.floor(cfg.smartWarn)
    cfg.smartCritical=math.min(math.floor(cfg.smartCritical),cfg.smartWarn-1)
end
-- Start a new setup on Smart Fuel. Keep Consumed mAh as the historical
-- fallback in DEFAULTS for older stored layouts that omit the method.
local function newSettings()
    local cfg={batteryMethod=4}
    normalise(cfg)
    return cfg
end
local function packConfigured(cfg)
    return cfg.chemistry>0 and cfg.cellCount>0 and cfg.capacityMah>=100
end
local function settingsVersion(cfg)
    if not cfg.rxAlarm or cfg.rxLimit~=RX_LIMIT then return 6 end
    if cfg.flightStart==3 or cfg.autoHeight~=DEFAULT_AUTO_HEIGHT or cfg.autoDirection~=1 then return 5 end
    if cfg.smartWarn~=SMART_WARN or cfg.smartCritical~=SMART_CRITICAL then return 4 end
    if cfg.batteryMethod==4 or not packConfigured(cfg) then return 3 end
    return 2
end
-- Circular lists of numbers. Only adjacent, fresh samples form a segment.
local function resetAverage(w)
    w.avgTimes,w.avgValues,w.avgIntegral,w.avgDuration,w.avgSegments,w.avgDrops,w.avgFresh={},{},0,0,0,0,nil
    w.avgFirst,w.avgCount,w.avgLimit=1,0,nil
end
local function sumAverage(w,fresh)
    local times,values,integral,duration,segments=w.avgTimes,w.avgValues,0,0,0
    local previous=w.avgFirst
    for _=2,w.avgCount do
        local i=previous%w.avgLimit+1
        local span=times[i]-times[previous]
        if span>0 and span<=fresh then integral=integral+(values[i]+values[previous])*0.5*span;duration=duration+span;segments=segments+1 end
        previous=i
    end
    w.avgIntegral,w.avgDuration,w.avgSegments,w.avgDrops,w.avgFresh=integral,duration,segments,0,fresh
end
local function average(w,now,vario,cfg)
    if not vario then
        if w.avgCount and w.avgCount>0 then resetAverage(w) end
        return nil
    end
    local times,values,fresh=w.avgTimes,w.avgValues,cfg.freshSeconds
    local limit=math.min(601,math.ceil(cfg.avgSeconds*10)+1)
    local first,n=w.avgFirst or 1,w.avgCount or 0
    if w.avgLimit~=limit then
        -- A shorter window discards only expired samples, a longer one
        -- preserves every sample still available in the previous window.
        local a,b,size={},{},0
        for j=1,n do
            local i=(first+j-2)%w.avgLimit+1
            if now-times[i]<=cfg.avgSeconds then size=size+1;a[size],b[size]=times[i],values[i] end
        end
        first,n,times,values=1,size,a,b
        w.avgTimes,w.avgValues,w.avgLimit,w.avgFirst,w.avgCount,w.avgFresh=a,b,limit,first,n,nil
    end
    if w.avgFresh~=fresh then sumAverage(w,fresh) end
    while n>0 and (now-times[first]>cfg.avgSeconds or n>=limit) do
        local nextIndex=first%limit+1
        if n>1 then
            local span=times[nextIndex]-times[first]
            if span>0 and span<=fresh then
                w.avgIntegral=w.avgIntegral-(values[nextIndex]+values[first])*0.5*span
                w.avgDuration=w.avgDuration-span;w.avgSegments=w.avgSegments-1
            end
        end
        first,n,w.avgDrops=nextIndex,n-1,w.avgDrops+1
    end
    if w.avgSegments<=0 then w.avgIntegral,w.avgDuration,w.avgSegments=0,0,0 end
    local index=(first+n-1)%limit+1
    if n>0 then
        local prev=(index-2)%limit+1
        local span=now-times[prev]
        if span>0 and span<=fresh then
            w.avgIntegral=w.avgIntegral+(vario+values[prev])*0.5*span;w.avgDuration=w.avgDuration+span;w.avgSegments=w.avgSegments+1
        end
    end
    times[index],values[index]=now,vario
    w.avgFirst,w.avgCount=first,n+1
    if w.avgDrops>=256 then sumAverage(w,fresh) end
    if w.avgDuration>0 then return w.avgIntegral/w.avgDuration end
end
local function resetSamples(w)
    w.filter=nil; w.altSample=nil; w.history={};w.lastHistory=nil;resetAverage(w)
    w.data.vario,w.data.average=nil,nil
end
local function dropSmartFuel(w)
    w.smartFuel,w.smartInputs=nil,nil
    w.batteryState=SoarBattery.new()
    w.data.battery=nil
end
local function clearStart(session)
    session.motorSince,session.heightSince,session.heightSide=nil,nil,nil
end
local function changed(w,kind,markDirty)
    if not Soar.valid(w) then return end
    normalise(w.cfg);w.generation=w.generation+1;w.nextPoll=0;w.refresh=true
    clearStart(w.session)
    if kind=="read" or kind=="preview" or kind=="power" or (kind=="ground" and w.smartFuel) then
        dropSmartFuel(w)
    end
    if kind=="altitude" or kind=="reference" then
        if kind=="altitude" then w.cfg.zeroReady=false end
        w.data.altitude=nil;w.data.maxAltitude=nil;w.data.gain=nil;w.session.startAltitude=nil;resetSamples(w)
    elseif kind=="vario" then resetSamples(w)
    elseif kind=="preview" then
        resetSamples(w);w.session={flightTime=0,motorTime=0};w.data={};w.lastPoll=nil
    elseif kind=="image" then w.loadedImagePath=nil;w.bitmap=nil end
    if kind=="preview" or (kind=="log" and not w.cfg.logEnabled) then
        SoarFlightLog.suspend(w,true)
        w.logVisible=nil
    end
    if kind=="auto-log" and not w.cfg.autoLogEnabled then w.logDue=nil end
    if markDirty~=false then
        if kind~="read" then w.backupReady=true end
        Soar.dirty()
    end
    Soar.invalidate()
end
local function create()
    local key,name=Soar.modelKey()
    local w={cfg=newSettings(),sources={},data={modelName=name,flightTime=0,motorTime=0},history={},avgTimes={},avgValues={},avgIntegral=0,avgDuration=0,avgSegments=0,avgDrops=0,
        generation=1,configGeneration=0,nextPoll=0,nextImage=0,refresh=true,modelKey=key,
        batteryState=SoarBattery.new(),session={flightTime=0,motorTime=0},alerts={},sourceErrors={}}
    if CATEGORY_SYSTEM and (MAIN_VOLTAGE or SYSTEM_MAIN_VOLTAGE) then
        w.sources.txSource=Soar.selected(Soar.call(system.getSource,{category=CATEGORY_SYSTEM,member=MAIN_VOLTAGE or SYSTEM_MAIN_VOLTAGE}))
    end
    return w
end
-- ETHOS keeps widget storage as a list in write order: storage.read ignores the
-- key and returns the next stored value, and one widget holds at most 256 bytes.
-- Schema 2: schema, all non-text settings packed in one text, the 17 sources,
-- then imageName and modelName. Append only: a new setting goes to the end of
-- DEFAULTS (packed text), anything else after modelName.
-- Smart Fuel and incomplete pack setups use schema 3 and SS2 setup copies.
-- Older readers would clamp method 4 to Voltage estimate, or 0 to a real value.
-- Custom Smart Fuel thresholds use schema 4 / SS3. Height only and custom
-- launch settings add two more numbers (schema 5 / SS4). A changed RX voltage
-- alert adds the last two values (schema 6 / SS5). At the defaults
-- keep the exact earlier packed layouts.
local STORE_LIMIT=256
local PACKED,SOURCE_NAMES,DEFAULT_NAMES={},{},{}
for i,d in ipairs(DEFAULTS) do
    DEFAULT_NAMES[i]=d[1]
    if type(d[2])~="string" then PACKED[#PACKED+1]=d end
end
for i,d in ipairs(SOURCE_DEFS) do SOURCE_NAMES[i]=d[1] end
-- Schema 1 wrote every setting, then every source:
-- 2026.10-v1: 32 settings (no idleCurrentFloor), 16 sources;
-- 2026.10-v2 and 2026.11-v1: 33 settings, 16 sources;
-- 2026.11-v3: 41 settings, 17 sources.
local LEGACY_B={}
for i=1,33 do LEGACY_B[i]=DEFAULT_NAMES[i] end
local LEGACY_C={}
for i=1,41 do LEGACY_C[i]=DEFAULT_NAMES[i] end
local LEGACY_A={}
for _,name in ipairs(LEGACY_B) do if name~="idleCurrentFloor" then LEGACY_A[#LEGACY_A+1]=name end end
local function storedSize(v)
    if v==nil then return 1 end
    local kind=type(v)
    if kind=="boolean" then return 2 end
    if kind=="string" then return 2+#v end
    if kind=="number" then return (v==math.floor(v) and v>=-2147483648 and v<2147483648) and 5 or 9 end
    return 5
end
local function packNumber(v)
    if v==math.floor(v) and v>-1e9 and v<1e9 then return string.format("%d",v) end
    return (string.format("%.4f",v):gsub("0+$",""):gsub("%.$",""))
end
local function packSettings(cfg)
    local parts,version={},settingsVersion(cfg)
    for i,d in ipairs(PACKED) do
        if (d[1]=="smartWarn" and version<4) or (d[1]=="autoHeight" and version<5)
            or (d[1]=="rxAlarm" and version<6) then break end
        local v=cfg[d[1]]
        if type(v)=="boolean" then parts[i]=v and "1" or "0" else parts[i]=packNumber(v) end
    end
    return table.concat(parts,",")
end
local function unpackSettings(cfg,text)
    cfg.batteryMethod=nil
    if type(text)~="string" then return end
    local i=0
    for item in text:gmatch("[^,]+") do
        i=i+1
        local d=PACKED[i]
        if not d then break end
        if type(d[2])=="boolean" then
            if item=="1" then cfg[d[1]]=true elseif item=="0" then cfg[d[1]]=false end
        else
            local v=tonumber(item)
            if v then cfg[d[1]]=v end
        end
    end
end
-- Setup backup beside the model. ETHOS can leave a widget's stored block empty
-- after Lua has been stopped, so the last saved setup is also kept in two
-- alternating files. A source is kept as category, member and options, and is
-- used again only when the recreated source still has the same name.
local SetupBackup=(function()
    local M={}
    local function checksum(bytes)
        local hash=5381
        for i=1,#bytes do hash=(hash*33.0+bytes:byte(i))%2147483647 end
        return math.floor(hash)
    end
    local function hex(text) return (text:gsub(".",function(c) return string.format("%02x",c:byte()) end)) end
    local function unhex(text) return (text:gsub("%x%x",function(h) return string.char(tonumber(h,16)) end)) end
    local function usable(key) return type(key)=="string" and key~="" and #key<=512 end
    local function base(key) return "/scripts/sd"..string.format("%08x",checksum(key)) end
    local function slot(path)
        local file=Soar.call(io.open,path,"rb")
        if not file then return nil end
        local bytes=Soar.call(io.read,file,4096)
        Soar.call(io.close,file)
        return type(bytes)=="string" and bytes or ""
    end
    local function parse(bytes,identity,suffix)
        if not bytes then return nil end
        local body,version,id,sequence,content,check=bytes:match("^(SS([12345])|(%x+)|(%d+)|(.*|))(%d+)\n$")
        if not body or tonumber(check)~=checksum(body) or id~=identity then return nil end
        sequence=tonumber(sequence)
        if not sequence or sequence<1 or sequence>1000000000 or (sequence%2==1 and "a.cfg" or "b.cfg")~=suffix then return nil end
        local settings,image,name,sources=content:match("^([^|]*)|(%x*)|(%x*)|([^|]*)|$")
        if not settings then return nil end
        local cfg={}
        unpackSettings(cfg,settings)
        normalise(cfg)
        if settingsVersion(cfg)~=tonumber(version)+1 or (version~="1" and packSettings(cfg)~=settings) then return nil end
        return {sequence=sequence,content=content,settings=settings,image=unhex(image),name=unhex(name),sources=sources}
    end
    -- Newest valid copy for this model, or nil.
    function M.load(key)
        if not usable(key) then return nil end
        local identity,path,best=hex(key),base(key),nil
        for _,suffix in ipairs({"a.cfg","b.cfg"}) do
            local item=parse(slot(path..suffix),identity,suffix)
            if item and (not best or item.sequence>best.sequence) then best=item end
        end
        M.cache={key=key,sequence=best and best.sequence or 0,content=best and best.content or nil}
        return best
    end
    local function identityOf(source) return source:category(),source:member(),source:options(),source:name() end
    function M.save(w,settings,image,name)
        local key=w.modelKey
        if not usable(key) then return false end
        local parts={}
        for i,sourceName in ipairs(SOURCE_NAMES) do
            local source,item=w.sources[sourceName],""
            if source then
                local ok,category,member,options,label=pcall(identityOf,source)
                if ok and type(category)=="number" and type(member)=="number" and type(label)=="string" then
                    item=string.format("%d,%d,%d,%s",category,member,type(options)=="number" and options or 0,hex(label))
                end
            end
            parts[i]=item
        end
        local content=settings.."|"..hex(image).."|"..hex(name).."|"..table.concat(parts,";").."|"
        local cache=M.cache
        if not cache or cache.key~=key then M.load(key);cache=M.cache end
        if cache.content==content then return true end
        local sequence=cache.sequence+1
        local body="SS"..(settingsVersion(w.cfg)-1).."|"..hex(key).."|"..sequence.."|"..content
        local bytes=body..checksum(body).."\n"
        local path=base(key)..(sequence%2==1 and "a.cfg" or "b.cfg")
        local file=Soar.call(io.open,path,"w")
        if not file then return false end
        local wrote=pcall(io.write,file,bytes)
        local closed=pcall(io.close,file)
        if wrote and closed and slot(path)==bytes then
            M.cache={key=key,sequence=sequence,content=content}
            return true
        end
        return false
    end
    -- Fills an empty widget from the newest copy. Returns the number of sources
    -- that are no longer in the model, or nil when there is no copy.
    function M.restore(w)
        local backup=M.load(w.modelKey)
        if not backup then return nil end
        unpackSettings(w.cfg,backup.settings)
        w.cfg.imageName,w.cfg.modelName=backup.image,backup.name
        local index,missing=0,0
        for item in (backup.sources..";"):gmatch("([^;]*);") do
            index=index+1
            local sourceName=SOURCE_NAMES[index]
            if not sourceName then break end
            if item~="" then
                local category,member,options,label=item:match("^(%d+),(%d+),(%d+),(%x*)$")
                local source=category and Soar.selected(Soar.call(system.getSource,
                    {category=tonumber(category),member=tonumber(member),options=tonumber(options)}))
                local ok,_,_,_,current=pcall(identityOf,source)
                if source and ok and current==unhex(label) then
                    w.sources[sourceName]=source
                else missing=missing+1 end
            else w.sources[sourceName]=nil end
        end
        return missing
    end
    return M
end)()
local function read(w)
    if not Soar.valid(w) then return end
    w.readDone=true
    local get=storage.read
    local schema=Soar.call(get,"schema")
    if schema~=nil and not (type(schema)=="number" and schema%1==0 and schema>=1 and schema<=6) then w.configError="Unsupported settings version";w.readOnly=true;return end
    -- Settings missing from an older layout receive their defaults.
    w.cfg.idleCurrentFloor=0.3
    w.cfg.smartWarn,w.cfg.smartCritical=SMART_WARN,SMART_CRITICAL
    w.cfg.autoHeight,w.cfg.autoDirection=DEFAULT_AUTO_HEIGHT,1
    w.cfg.rxAlarm,w.cfg.rxLimit=true,RX_LIMIT
    local raw={}
    -- Nothing stored: use the copy beside the model when there is one.
    local missing
    if schema==nil then missing=SetupBackup.restore(w) end
    if missing then
        w.restored={at=Soar.now(),missing=missing}
    elseif schema and schema>=2 then
        local settings=Soar.call(get,"settings")
        unpackSettings(w.cfg,settings)
        if schema>=3 then
            normalise(w.cfg)
            if settingsVersion(w.cfg)~=schema or packSettings(w.cfg)~=settings then
                w.configError="Unsupported settings version";w.readOnly=true;return
            end
        end
        for _,name in ipairs(SOURCE_NAMES) do raw[name]=Soar.call(get,name) end
        local image,name=Soar.call(get,"imageName"),Soar.call(get,"modelName")
        if type(image)=="string" then w.cfg.imageName=image end
        if type(name)=="string" then w.cfg.modelName=name end
    else
        -- Schema 1 (or nothing stored): recognise the layout from value types.
        -- Position 34 holds modelName (text) unless the layout is 2026.10-v1;
        -- position 35 holds logEnabled (boolean) only in 2026.11-v3.
        local values={}
        for i,name in ipairs(LEGACY_B) do values[i]=Soar.call(get,name) end
        local names,count,first,firstRead=LEGACY_B,16,nil,true
        if type(values[33])~="string" then
            -- 2026.10-v1: position 34 is already the first source.
            names,first=LEGACY_A,values[33]
        else
            local nextValue=Soar.call(get,"logEnabled")
            if type(nextValue)=="boolean" then
                -- 2026.11-v3: 41 settings, then 17 sources.
                names,count,firstRead=LEGACY_C,17,false
                values[34]=nextValue
                for i=35,#LEGACY_C do values[i]=Soar.call(get,LEGACY_C[i]) end
            else
                -- 2026.10-v2 and 2026.11-v1: position 35 is the first source.
                first=nextValue
            end
        end
        if schema==1 or values[1]~=nil then w.cfg.batteryMethod=nil end
        for i,name in ipairs(names) do if values[i]~=nil then w.cfg[name]=values[i] end end
        for i=1,count do
            local name=SOURCE_NAMES[i]
            if i==1 and firstRead then raw[name]=first else raw[name]=Soar.call(get,name) end
        end
    end
    normalise(w.cfg)
    if schema and schema<3 and (w.cfg.batteryMethod==4 or settingsVersion(w.cfg)>=4) then
        w.configError="Unsupported settings version";w.readOnly=true;return
    end
    -- Do not turn an unresolved stored name into a saved explicit None.
    local values,retained=SourcePersistence.decode(raw,Soar.restore)
    for _,name in ipairs(SOURCE_NAMES) do if raw[name]~=nil then w.sources[name]=values[name] end end
    w.sourceFallback,w.sourceReadModel=retained,select(1,Soar.modelKey())
    -- The copy is written only for a setup that was stored, restored or changed here.
    w.backupReady=schema~=nil or missing~=nil or nil
    -- A read refreshes runtime state without requesting persistence of defaults.
    -- A restored setup is saved back to the model.
    changed(w,"read",missing~=nil)
end
-- ETHOS does not call read for a widget that has nothing stored, so a widget put
-- back on the screen starts here without a read. The copy is used before anything
-- else can mark the defaults as a setup worth saving.
local function restoreUnread(w)
    if w.readDone then return end
    w.readDone=true
    if w.readOnly or w.backupReady then return end
    local missing=SetupBackup.restore(w)
    if not missing then return end
    w.cfg.idleCurrentFloor=w.cfg.idleCurrentFloor or 0.3
    normalise(w.cfg)
    w.restored={at=Soar.now(),missing=missing}
    w.backupReady=true
    changed(w,"read",true)
end
local function write(w)
    if not Soar.valid(w) or w.readOnly then return end
    normalise(w.cfg)
    local sourceModel=Soar.modelKey()
    local packed,sources=packSettings(w.cfg),{}
    local schema=settingsVersion(w.cfg)
    local size=storedSize(schema)+storedSize(packed)
    for i,name in ipairs(SOURCE_NAMES) do
        sources[i]=SourcePersistence.value(w,name,w.sources[name],sourceModel)
        size=size+storedSize(sources[i])
    end
    -- Settings and sources always fit; only the names can exceed the limit.
    local image,name=w.cfg.imageName,w.cfg.modelName
    if size+storedSize(image)+storedSize(name)>STORE_LIMIT then name="" end
    if size+storedSize(image)+storedSize(name)>STORE_LIMIT then image="" end
    w.storageNote=image~=w.cfg.imageName and "Image file name too long to save. Choose a shorter name." or nil
    storage.write("schema",schema)
    storage.write("settings",packed)
    -- Every position is written, also an empty source, so later values keep their place.
    for i,key in ipairs(SOURCE_NAMES) do storage.write(key,sources[i]) end
    storage.write("imageName",image)
    storage.write("modelName",name)
    w.backupPending,w.backupAttempts,w.backupNext=w.generation,0,nil
end
local function imagePath(name)
    if type(name)~="string" then return "" end
    name=name:gsub("\\","/"):gsub("^BITMAPS:/","/bitmaps/")
    if name=="" or name:sub(-1)=="/" or name:find("..",1,true) then return "" end
    if not name:find("/",1,true) and not name:find(":",1,true) then name="/bitmaps/models/"..name end
    return name
end
local function imageDimensions(bytes)
    local function n(at,count,little)
        if type(bytes)~="string" or at+count-1>#bytes then return nil end
        local v=0;for i=0,count-1 do v=v*256+bytes:byte(little and at+count-1-i or at+i) end;return v
    end
    if type(bytes)~="string" then return nil,nil,"Image file unavailable" end
    if bytes:sub(1,8)=="\137PNG\r\n\26\n" and bytes:sub(13,16)=="IHDR" then
        if bytes:byte(25)~=8 or (bytes:byte(26)~=2 and bytes:byte(26)~=6) then return nil,nil,"Use 8-bit RGB/RGBA PNG" end
        return n(17,4),n(21,4)
    elseif bytes:sub(1,2)=="BM" then
        local h=n(23,4,true);if h and h>=2147483648 then return nil,nil,"Use PNG instead of top-down BMP" end
        return n(19,4,true),h
    elseif bytes:sub(1,2)=="\255\216" then
        local at=3
        while at+8<=#bytes do
            if bytes:byte(at)~=255 then break end
            local marker=bytes:byte(at+1)
            if marker==255 then at=at+1
            elseif marker==216 or marker==1 or (marker>=208 and marker<=215) then at=at+2
            else
                local length=n(at+2,2);if not length or length<2 then break end
                if marker>=192 and marker<=207 and marker~=196 and marker~=200 and marker~=204 then return n(at+7,2),n(at+5,2) end
                if marker==218 or marker==217 then break end;at=at+length+2
            end
        end
    end
    return nil,nil,"Unsupported image header"
end
local function updateImage(w,now)
    if now<w.nextImage then return end;w.nextImage=now+1
    local requested=w.cfg.imageMode==1 and Soar.call(model.bitmap) or w.cfg.imageName
    if w.cfg.imageMode==3 then requested="" end
    local path=imagePath(requested)
    if path==w.loadedImagePath then return end
    w.loadedImagePath=path;w.bitmap=nil;w.bitmapWidth=nil;w.bitmapHeight=nil;w.imageError=nil
    if path=="" then return end
    local h=Soar.call(io.open,path,"r");local bytes
    if h then bytes=Soar.call(io.read,h,4096);pcall(io.close,h) end
    local width,height,problem=imageDimensions(bytes)
    if not width or not height or width<1 or height<1 then w.imageError=problem or "Invalid image"
    elseif width>800 or height>480 or width*height>160000 then w.imageError="Image too large: max 160k pixels"
    else
        local usage=Soar.call(system.getMemoryUsage) or {}
        local free=usage.luaBitmapsRamAvailable
        if Soar.finite(free) and free<width*height*4+65536 then w.imageError="Not enough bitmap memory"
        else
            local bitmap=IMAGE_CACHE[path] or Soar.call(lcd.loadBitmap,path,false)
            if bitmap then w.bitmap=bitmap;IMAGE_CACHE[path]=bitmap;w.bitmapWidth=width;w.bitmapHeight=height
            else w.imageError="Image could not be decoded" end
        end
    end
end
local function batteryConfig(w)
    -- Reuse just the inputs consumed by SoarBattery. Its comparison snapshot
    -- is private, so source changes are still detected on the next poll.
    local cfg=w.powerInputs or {}
    w.powerInputs=cfg
    local c,s=w.cfg,w.sources
    cfg.chemistry,cfg.cellCount,cfg.capacityMah,cfg.batteryMethod=c.chemistry,c.cellCount,c.capacityMah,c.batteryMethod
    cfg.endDelay,cfg.idleCurrentFloor,cfg.modelKey,cfg.preview=c.endDelay,c.idleCurrentFloor,w.modelKey,c.preview
    cfg.voltageSource,cfg.currentSource,cfg.consumptionSource,cfg.percentSource=s.voltageSource,s.currentSource,s.consumptionSource,s.percentSource
    cfg.voltageConfigured,cfg.sessionKey,cfg.sourceKey=c.voltageConfigured,c.sessionKey,c.sourceKey
    return cfg
end
-- Battery qualification and approval depend on motor state and the shared
-- idle-current check, independently of the launch reference and flight log.
local function smartMotor(w,v)
    local c,s=w.cfg,w.sources
    local motor=SourcePersistence.value(w,"motorSource",s.motorSource,w.modelKey)
    if motor then
        if v.motorSource==nil or not Soar.freshGate(motor,c.freshSeconds) then return false,"CHECK MOTOR" end
        if v.motorSource>c.motorThreshold then return false,c.motorMode==2 and "MOTOR ARMED" or "MOTOR RUNNING" end
    elseif c.motorMode==2 or not v.currentSource then return false,"CHECK MOTOR"
    elseif v.currentSource>=c.motorCurrent then return false,"MOTOR RUNNING" end
    return true
end
local function smartArgs(w,v)
    local c,s=w.cfg,w.sources
    local a=w.smartInputs or {}
    w.smartInputs=a
    a.model,a.chemistry,a.cells,a.capacity=w.modelKey,c.chemistry,c.cellCount,c.capacityMah
    a.voltageSource,a.currentSource,a.consumptionSource=s.voltageSource,s.currentSource,s.consumptionSource
    a.delay,a.fresh=c.endDelay,c.freshSeconds
    a.warn,a.critical=c.smartWarn,c.smartCritical
    a.idle=math.min(1.5,math.max(c.idleCurrentFloor,3*c.capacityMah/20000))
    a.valid=not w.readOnly and not c.preview and c.modelType==2 and c.batteryMethod==4 and packConfigured(c)
    -- A zero-meter start can already show an estimate while awaiting acceptance.
    a.ground,a.idleStatus=smartMotor(w,v)
    return a
end
local function sampleSmartForAction(w)
    local generation,s,fresh=w.generation,w.sources,w.cfg.freshSeconds
    local v={motorSource=Soar.sample(s.motorSource,"control",fresh),
        currentSource=Soar.sample(s.currentSource,"current",fresh)}
    if not Soar.valid(w) or generation~=w.generation or Soar.modelKey()~=w.modelKey then return nil end
    return smartArgs(w,v)
end
local function groundSafe(w)
    if w.cfg.preview then return false,"Turn off synthetic preview first." end
    local generation=w.generation
    if (w.session.manual or w.session.auto) and not w.sources.flightSource then return false,"End the flight before resetting altitude." end
    if w.sources.flightSource then
        local flight=Soar.sample(w.sources.flightSource,"control",w.cfg.freshSeconds)
        if flight==nil then return false,"Flight switch state is unknown." end
        if flight>0 then return false,"End the flight before resetting altitude." end
    end
    if w.cfg.modelType==2 then
        if w.sources.motorSource then
            local motor=Soar.sample(w.sources.motorSource,"control",w.cfg.freshSeconds)
            if motor==nil then return false,"Motor state is unknown." end
            if motor>w.cfg.motorThreshold then return false,"Stop the motor first." end
        elseif w.sources.currentSource then
            local current=Soar.sample(w.sources.currentSource,"current",w.cfg.freshSeconds)
            if current==nil then return false,"Motor current is unknown." end
            if current>=w.cfg.motorCurrent then return false,"Stop the motor first." end
        end
    end
    if not Soar.valid(w) or w.generation~=generation or Soar.modelKey()~=w.modelKey then return false,"Model or configuration changed." end
    return true
end
local function zeroAltitude(w)
    if not Soar.valid(w) then return false,"Widget unavailable." end
    local safe,problem=groundSafe(w);if not safe then return false,problem end
    local generation=w.generation
    local altitude=Soar.sample(w.sources.altitudeSource,"altitude",w.cfg.freshSeconds)
    if not Soar.valid(w) or w.generation~=generation then return false,"Configuration changed." end
    if not Soar.finite(altitude) then return false,"Select a live altitude source in metres or feet." end
    w.cfg.zeroOffset=altitude;w.cfg.zeroReady=true
    if w.cfg.altitudeMode==1 then
        resetSamples(w)
        w.data.altitude=0;w.data.maxAltitude=0;w.data.gain=0;w.session.startAltitude=0
    end
    changed(w,"zero");return true
end
local function newFlight(w)
    if not Soar.valid(w) then return false,"Widget unavailable." end
    local safe,problem=groundSafe(w);if not safe then return false,problem end
    w.session={flightTime=0,motorTime=0};w.data.flightTime=0;w.data.motorTime=0
    w.data.maxAltitude=nil;w.data.gain=nil;resetSamples(w)
    changed(w,"session");return true
end
local function showMessage(message)
    if form and type(form.openDialog)=="function" then
        FormLifecycle.openDialog({title="SoarDeck",message=message,buttons={{label="OK",action=function() return true end}}})
    end
end
local function confirmAction(w,title,message,action,onCancel)
    if not Soar.valid(w) then return end
    local key,generation=w.modelKey,w.generation
    if type(form.openDialog)~="function" then return end
    FormLifecycle.openDialog({title=title,message=message,buttons={{label="Cancel",action=function()
        if onCancel then onCancel() end
        return true
    end},
        {label="Confirm",action=function()
            local currentKey=Soar.modelKey()
            if not Soar.valid(w) or w.generation~=generation or currentKey~=key then return true end
            local ok,problem=action(w)
            if not ok and Soar.valid(w) then w.actionProblem=problem or "Action could not be completed." end
            Soar.invalidate();return true
        end}}})
end
local function batteryReadingSummary(cfg,result)
    local lines={string.format("Setup: %dS %s / %d mAh",cfg.cellCount,
        ({"LiPo","LiHV","Li-ion","LiFe"})[cfg.chemistry],cfg.capacityMah)}
    if result.voltage then
        lines[#lines+1]=string.format("Measured: %.2f V pack / %.2f V per configured cell.",result.voltage,result.voltage/cfg.cellCount)
    end
    if result.counterPercent and result.referenceLow then
        lines[#lines+1]=string.format("Remaining: counter %.1f%% / voltage %.1f-%.1f%%.",
            result.counterPercent,result.referenceLow,result.referenceHigh)
    end
    return table.concat(lines,"\n")
end
local function batteryCheckMessage(cfg, result, problem)
    result=result or {}
    local explanations={
        ["arm-not-off"]="Stop/disarm the motor before accepting.",
        ["telemetry-lost"]="Battery telemetry is unavailable.",
        ["voltage"]="Select a live motor-battery voltage source.",
        ["current"]="Select a live motor-current source.",
        ["consumption"]="Select a live consumed-mAh source.",
        ["missing"]="Battery voltage, current or consumed mAh is missing.",
        ["configuration"]="Check battery type, cell count and capacity.",
        ["method"]="Select a valid battery measurement method.",
        ["check-expired"]="Battery check expired; wait for a new check.",
        ["readings-changed"]="Battery readings changed; wait for a new check.",
        ["stale-confirmation"]="Battery check changed; open Accept again.",
        ["setup-changed"]="Battery setup changed; wait for a new check.",
        ["already-accepted"]="This battery counter is already accepted.",
        ["no-reset"]="There is no battery-counter reset to accept.",
        ["preview"]="Turn off synthetic preview before accepting.",
    }
    local reason=problem or result.reason or result.status
    if reason=="cells" or reason=="blocked" or (not problem and result.status=="blocked") then
        local message=batteryReadingSummary(cfg,result)
        if reason=="cells" then
            return message.."\nVoltage per cell is too high. Check cell count, chemistry and pack voltage source."
        end
        if result.lowCellVoltage then
            return message.."\nVoltage per cell is below the configured range. Check cell count, chemistry and pack voltage source."
        end
        if result.difference then
            message=message..string.format("\nCounter is %.1f percentage points %s than the voltage estimate.",
                result.difference,result.counterAbove and "higher" or "lower")
        end
        return message.."\nCheck pack charge, capacity and consumed mAh source."
    end
    if problem and explanations[problem] then return explanations[problem] end
    if result.status=="checking" then
        local seconds=Soar.finite(result.checkRemaining) and math.max(0,math.ceil(result.checkRemaining)) or 10
        local limit=Soar.finite(result.currentLimit) and string.format("%.2f",result.currentLimit) or "--"
        local function number(value,format) return Soar.finite(value) and string.format(format,value) or "--" end
        local reason=({["sampling-gap"]="sampling gap",["clock-backwards"]="clock changed",
            ["pack-reconnected"]="pack reconnected",["setup-changed"]="setup changed",
            voltage="voltage missing",current="current missing",consumption="mAh missing",
            load="current too high",unstable="voltage changed",["counter-reset"]="counter decreased",
            ["check-expired"]="check expired",["readings-changed"]="readings changed",recheck="new check"})[result.checkRestartReason]
        local message="Checking pack: "..seconds.." s left.\n10 s at <= "..limit.." A; voltage span <= 0.20 V.\nNow: "
            ..number(result.voltage,"%.2f").." V / "..number(result.current,"%.2f").." A / "..number(result.consumed,"%.0f").." mAh."
        if reason then message=message.."\nRestart: "..reason.." ("..(result.checkRestarts or 0)..")." end
        return message
    end
    if result.status=="manual" and not result.canAccept then return explanations["arm-not-off"] end
    return explanations[result.reason] or explanations[result.status] or "Wait for the battery check; keep the motor off."
end
local function sampleBatteryForAction(current)
        local generation=current.generation
        local sources=current.sources
        local r={}
        for _,entry in ipairs({{"voltage","voltageSource","voltage"},{"current","currentSource","current"},
            {"consumed","consumptionSource","capacity"},{"percent","percentSource","percent"},{"cellMin","cellMinSource","voltage"}}) do
            r[entry[1]]=Soar.sample(sources[entry[2]],entry[3],current.cfg.freshSeconds)
            if not Soar.valid(current) or current.generation~=generation then return false,"Configuration changed." end
        end
        r.live=r.voltage~=nil or r.consumed~=nil or r.percent~=nil
        if sources.motorSource then
            local motor=Soar.sample(sources.motorSource,"control",current.cfg.freshSeconds)
            r.armOff=motor~=nil and motor<=current.cfg.motorThreshold
        elseif current.cfg.motorMode~=2 then r.armOff=r.current~=nil and r.current<current.cfg.motorCurrent end
        if not Soar.valid(current) or current.generation~=generation or Soar.modelKey()~=current.modelKey then return false,"Model or configuration changed." end
        return r
end
local function acceptBattery(w)
    if not Soar.valid(w) or w.cfg.preview or w.cfg.modelType~=2 or w.readOnly or Soar.modelKey()~=w.modelKey then return end
    if not packConfigured(w.cfg) then showMessage("Select chemistry, capacity and cells for the motor battery.");return end
    if w.cfg.batteryMethod==4 then
        local s=w.smartFuel
        if not s then showMessage("Wait for the Smart Fuel check.");return end
        local message,ticket=SmartFuel.review(s)
        if s.reason=="setup" then message="Smart Fuel requires LiPo or LiHV."
        elseif s.reason=="idle" then message=message..". Stop and disarm the motor. Check motor status and idle current." end
        if not ticket then showMessage(message);return end
        confirmAction(w,"Smart Fuel",message,function(current)
            local args=sampleSmartForAction(current)
            if not args or current.smartFuel~=s then return false,"Model or battery setup changed." end
            local now=Soar.now()
            local ok,problem=SmartFuel.confirm(s,ticket,now,args)
            if ok then SmartFuel.beep(current,now) end
            current.nextPoll,current.refresh=0,true
            return ok,problem
        end)
        return
    end
    local readings,problem=sampleBatteryForAction(w)
    if not readings then showMessage(problem);return end
    local result=SoarBattery.resumeFromMenu(w.batteryState,batteryConfig(w),readings,Soar.now())
    w.data.battery=result
    if not result.canAccept then showMessage(batteryCheckMessage(w.cfg,result));return end
    local ticket=result.ticket
    local state=w.batteryState
    SoarBattery.holdForConfirmation(state,batteryConfig(w),Soar.now(),ticket)
    confirmAction(w,"Accept battery?",batteryReadingSummary(w.cfg,result).."\nCheck actual charge, capacity and consumed mAh.",function(current)
        local r,problem=sampleBatteryForAction(current)
        if not r then return false,problem end
        local ok,problem,checked=SoarBattery.confirm(current.batteryState,batteryConfig(current),r,Soar.now(),ticket)
        if not ok then return false,batteryCheckMessage(current.cfg,checked,problem) end
        return true
    end,function() SoarBattery.cancelConfirmation(state,ticket) end)
end
local function flightSwitch(w)
    return SourcePersistence.value(w,"flightSource",w.sources.flightSource,w.modelKey)
end
local function motorConfirmed(w,data)
    local cfg,s=w.cfg,w.sources
    if cfg.modelType==1 then return true end
    if not data.motorKnown then return false end
    if not s.motorSource then
        return not SourcePersistence.value(w,"motorSource",nil,w.modelKey) and Soar.freshGate(s.currentSource,cfg.freshSeconds)
    end
    return Soar.freshGate(s.motorSource,cfg.freshSeconds)
        and (not data.motorReady or Soar.freshGate(s.throttleSource,cfg.freshSeconds))
end
local function updateFlight(w,data,flight,now,dt)
    local cfg,session,s=w.cfg,w.session,w.sources
    local switch=flightSwitch(w)
    data.flightKnown=not switch or flight~=nil
    if switch or cfg.flightStart==1 then
        session.auto,session.autoHold,session.lostSince=nil,nil,nil
        if switch then session.manual=nil end
    elseif session.auto then
        if data.live then session.lostSince=nil
        else
            if not session.lostSince or now<session.lostSince then session.lostSince=now end
            if now-session.lostSince>=cfg.endDelay then session.auto,session.lostSince=nil,nil end
        end
    end
    if switch or session.manual or session.auto then clearStart(session)
    else
        -- Always compare against launch, including when the display shows MSL.
        local altitude=data.rawAltitude and Soar.freshGate(s.altitudeSource,cfg.freshSeconds)
        local height=altitude and data.altitude and (cfg.altitudeMode==1 and data.altitude or data.gain)
        local side
        if height and height>=cfg.autoHeight and cfg.autoDirection~=2 then side=1
        elseif height and height<=-cfg.autoHeight and cfg.autoDirection~=1 then side=-1 end
        local motor=cfg.flightStart~=3 and data.motorActive==true and motorConfirmed(w,data)
            and (altitude or (data.vario and not cfg.derivedVario and Soar.freshGate(s.varioSource,cfg.freshSeconds)))
        if cfg.flightStart==1 or session.autoHold then
            clearStart(session)
            -- A missing altitude is not evidence of landing. Height only is
            -- independent of motor detection for both start and rearming.
            if session.autoHold and height and math.abs(height)<cfg.autoHeight
                and (cfg.flightStart==3 or (not data.motorActive and motorConfirmed(w,data))) then session.autoHold=nil end
            if (motor or side) and cfg.logEnabled and not data.message then data.message="START FLIGHT TO LOG" end
        else
            -- Independent contiguous intervals. Never add motor and height
            -- time together, or bridge a gap, clock reset or sign reversal.
            if dt<=0 or dt>1 then clearStart(session) end
            session.motorSince=motor and (session.motorSince or now) or nil
            session.heightSince=side and (side==session.heightSide and session.heightSince or now) or nil
            session.heightSide=side
            if (session.motorSince and now-session.motorSince>=2) or (session.heightSince and now-session.heightSince>=3) then
                session.auto=true
                clearStart(session)
            end
        end
    end
    session.active=(switch and flight~=nil and flight>0) or (not switch and (session.manual==true or session.auto==true))
    return session.active
end
local function poll(w,now)
    local generation=w.generation
    local key,name=Soar.modelKey()
    if not Soar.valid(w) then return end
    if key~=w.modelKey then
        SoarFlightLog.suspend(w,true);w.logVisible,w.logBackUntil=nil,nil
        FormLifecycle.modelChanged(w,key)
        -- A reused callback must not carry another model's source selections/session.
        w.sourceFallback,w.sourceReadModel=nil,nil
        -- These defaults are not this model's setup: they must not replace its copy.
        w.backupReady,w.backupPending,w.restored,w.readDone,w.backupError=nil,nil,nil,nil,nil
        w.modelKey=key;w.sources={};w.cfg=newSettings()
        dropSmartFuel(w);w.session={flightTime=0,motorTime=0};resetSamples(w)
        w.data={modelName=name};w.generation=w.generation+1;return
    end
    if w.backupPending and w.backupReady then
        -- Never retry against a different revision. The next model write queues it.
        if w.readOnly or w.backupPending~=generation then w.backupPending=nil
        elseif not w.backupNext or now>=w.backupNext or now<w.backupNext-10 then
            if SetupBackup.save(w,packSettings(w.cfg),w.cfg.imageName,w.cfg.modelName) then
                w.backupPending,w.backupError=nil,nil
            else
                w.backupError=true
                w.backupAttempts=w.backupAttempts+1
                if w.backupAttempts>=3 then w.backupPending=nil
                else w.backupNext=now+5*w.backupAttempts end
            end
        end
    end
    local values,errors,units=w.sampleValues or {},{},w.sampleUnits or {}
    w.sampleValues,w.sampleUnits=values,units
    for _,d in ipairs(SOURCE_DEFS) do
        values[d[1]],errors[d[1]],units[d[1]]=Soar.sample(w.sources[d[1]],d[3],w.cfg.freshSeconds)
        if not Soar.valid(w) or w.generation~=generation then return end
    end
    local dt=w.lastPoll and now-w.lastPoll or 0
    if dt<0 or dt>w.cfg.freshSeconds then
        if dt<0 then w.history={};w.lastHistory=nil
        elseif w.lastPoll then
            local gapTime=w.lastPoll+math.min(1,dt/2)
            w.history[#w.history+1]={x=gapTime,valid=false}
        end
        dt=0;w.altSample=nil;w.filter=nil;resetAverage(w)
    end
    w.lastPoll=now
    local cfg=w.cfg
    local rawAltitude=values.altitudeSource
    local rawVario=values.varioSource
    if cfg.derivedVario then
        rawVario=nil
        local previous=w.altSample
        if rawAltitude and previous and now>previous.time and now-previous.time<=cfg.freshSeconds then
            local slope=(rawAltitude-previous.altitude)/(now-previous.time)
            if Soar.finite(slope) and math.abs(slope)<=100 then rawVario=slope end
        end
        w.altSample=rawAltitude and {altitude=rawAltitude,time=now} or nil
    else w.altSample=nil end
    if rawVario then
        local alpha=cfg.damping<=0 and 1 or (dt>0 and dt/(cfg.damping+dt) or 1)
        w.filter=w.filter and w.filter+(rawVario-w.filter)*alpha or rawVario
    else w.filter=nil end
    local data={modelName=cfg.modelName~="" and cfg.modelName or name,live=rawAltitude~=nil or rawVario~=nil,
        rawAltitude=rawAltitude,vario=w.filter,derived=cfg.derivedVario,preview=false,
        rxVoltage=values.rxSource,txVoltage=values.txSource,rf=values.rfSource,
        rfUnit=units.rfSource==UNIT_PERCENT and "%" or "dB",airspeed=values.airspeedSource,groundspeed=values.groundspeedSource,
        maxAltitude=w.data.maxAltitude,gain=w.data.gain,audioMode="ETHOS"}
    if rawAltitude~=nil and (cfg.altitudeMode==2 or cfg.zeroReady) then
        data.altitude=rawAltitude-(cfg.altitudeMode==1 and cfg.zeroOffset or 0)
        data.maxAltitude=math.max(data.maxAltitude or data.altitude,data.altitude)
        if not w.session.startAltitude and Soar.freshGate(w.sources.altitudeSource,cfg.freshSeconds) then w.session.startAltitude=data.altitude end
        if w.session.startAltitude then data.gain=data.altitude-w.session.startAltitude end
    end
    -- A live reading of 0 V is a dead or unplugged supply. A lost sensor is nil.
    if cfg.rxAlarm then data.rxLow=belowLimit(w,"rx",data.rxVoltage,cfg.rxLimit,0.1,2,now) or nil end
    data.altitudeLabel=cfg.altitudeMode==1 and "ALT REL" or "ALT SENSOR"
    if rawAltitude and cfg.altitudeMode==1 and not cfg.zeroReady then data.message="ZERO ALTITUDE BEFORE FLIGHT" end
    local restored=w.restored
    if restored then
        if now<restored.at or now-restored.at>=120 then w.restored=nil
        elseif not data.message then data.message=restored.missing>0 and "SETUP RESTORED - CHECK SOURCES" or "SETUP RESTORED FROM BACKUP" end
    end
    local motor=values.motorSource
    data.motorKnown=cfg.modelType==1 or motor~=nil or (not w.sources.motorSource and values.currentSource~=nil)
    data.motorActive=cfg.modelType==2 and ((motor~=nil and motor>cfg.motorThreshold)
        or (not w.sources.motorSource and values.currentSource~=nil and values.currentSource>=cfg.motorCurrent)) or false
    local motorDisarmed=data.motorKnown and not data.motorActive
    if cfg.modelType==2 and cfg.motorMode==2 then
        local armed=motor~=nil and motor>cfg.motorThreshold
        local throttle=values.throttleSource
        local span=cfg.throttleHigh-cfg.throttleLow
        data.motorReady=armed
        data.motorKnown=motor~=nil and (not armed or (throttle~=nil and span~=0))
        data.motorActive=nil
        if data.motorKnown then
            data.motorActive=armed and (throttle-cfg.throttleLow)*100/span>cfg.throttleGate
        end
        motorDisarmed=motor~=nil and not armed
    end
    local active=updateFlight(w,data,values.flightSource,now,dt)
    if active and data.live and dt>0 then w.session.flightTime=w.session.flightTime+dt end
    if active and data.live and data.motorActive and dt>0 then w.session.motorTime=w.session.motorTime+dt end
    data.flightTime=cfg.timerMode==2 and values.timerSource or w.session.flightTime
    data.motorTime=w.session.motorTime
    data.average=average(w,now,data.vario,cfg)
    if not w.lastHistory or now<w.lastHistory or now-w.lastHistory>=1 then
        -- Four fields keep a point small; motor is added only while the motor runs.
        local point={x=now,altitude=data.altitude,vario=data.vario,valid=data.live}
        if data.motorActive then point.motor=true end
        w.history[#w.history+1]=point
        w.lastHistory=now
    end
    while #w.history>301 or (#w.history>0 and now-w.history[1].x>300) do table.remove(w.history,1) end
    if w.smartFuel and (cfg.modelType~=2 or cfg.batteryMethod~=4 or not packConfigured(cfg)) then dropSmartFuel(w) end
    if cfg.modelType==2 then
        local readings={voltage=values.voltageSource,current=values.currentSource,consumed=values.consumptionSource,
            percent=values.percentSource,cellMin=values.cellMinSource,live=values.voltageSource~=nil or values.consumptionSource~=nil or values.percentSource~=nil,
            armOff=motorDisarmed}
        w.batteryReadings=readings
        if not packConfigured(cfg) then
            data.battery={method=cfg.batteryMethod,status="SETUP BATTERY",valid=false,
                voltage=readings.voltage,current=readings.current,consumed=readings.consumed,cellMin=readings.cellMin}
        elseif cfg.batteryMethod==4 then
            if not w.smartFuel then w.smartFuel={};w.batteryState=SoarBattery.new() end
            local s=SmartFuel.update(w.smartFuel,now,smartArgs(w,values))
            data.battery={method=4,status=s.status,reason=s.reason,estimated=true,valid=s.percent~=nil,
                band=s.band,accepted=s.accepted,
                percent=s.percent,remaining=s.remaining,consumed=s.used,voltage=s.voltage,
                current=s.current,cellMin=readings.cellMin}
        else
            data.battery=SoarBattery.update(w.batteryState,batteryConfig(w),readings,now)
        end
    else data.battery={status="not-fitted"};w.batteryReadings=nil end
    if not Soar.valid(w) or w.generation~=generation then return end
    local prior=w.data
    if prior.live~=data.live or prior.rxLow~=data.rxLow or prior.message~=data.message or prior.motorActive~=data.motorActive
        or prior.motorKnown~=data.motorKnown or (prior.altitude==nil)~=(data.altitude==nil)
        or (prior.vario==nil)~=(data.vario==nil) or not prior.battery or prior.battery.status~=data.battery.status
        or (prior.battery.percent~=nil and prior.battery.percent<=cfg.batteryReserve)~=(data.battery.percent~=nil and data.battery.percent<=cfg.batteryReserve)
        or prior.battery.reason~=data.battery.reason or prior.battery.band~=data.battery.band
        or prior.battery.accepted~=data.battery.accepted then w.refresh=true end
    w.data=data;w.sourceErrors=errors
    if cfg.logEnabled and not w.readOnly then SoarFlightLog.update(w,data,active,now,dt) end
    local reset=values.resetSource
    if reset~=nil then
        if reset>0 and w.resetWasOff==true then zeroAltitude(w) end
        w.resetWasOff=reset<=0
    else w.resetWasOff=nil end
end
local function preview(w,now)
    if w.smartFuel then dropSmartFuel(w) end
    local phase=now%60
    w.data={modelName=w.cfg.modelName~="" and w.cfg.modelName or "Duo Discus",altitude=312,vario=1.8,average=1.2,
        maxAltitude=428,gain=82,flightTime=522,motorTime=48,motorActive=false,motorKnown=true,
        rxVoltage=7.6,txVoltage=7.9,rf=98,rfUnit="%",airspeed=w.cfg.showAirspeed and 64 or nil,
        groundspeed=w.cfg.showGroundspeed and 58 or nil,live=true,derived=w.cfg.derivedVario,preview=true,audioMode="OFF",
        altitudeLabel="ALT REL",battery={percent=68,remaining=2244,consumed=1056,voltage=22.8,current=0,cellMin=3.78,
            method=w.cfg.batteryMethod,status=w.cfg.batteryMethod==4 and "SMART EST" or w.cfg.batteryMethod==3 and "estimate" or "accepted",valid=true}}
    if #w.history==0 then
        for i=0,120 do local t=now-120+i;local point={x=t,altitude=150+i*1.35+12*math.sin(i/14),vario=1.2+0.7*math.sin(i/7),valid=true};if i>15 and i<35 then point.motor=true end;w.history[#w.history+1]=point end
    end
    w.lastPoll=now
end
local function alarms(w,now)
    if w.cfg.preview then return end
    if AUDIO_OWNER and (not Soar.valid(AUDIO_OWNER) or now<(AUDIO_OWNER.audioOwnerAt or 0)
        or now>=(AUDIO_OWNER.audioUntil or 0)) then AUDIO_OWNER=nil end
    if AUDIO_OWNER and AUDIO_OWNER~=w then return end
    local battery,reserve=w.data.battery or {},w.cfg.batteryReserve
    -- A voltage estimate also falls while the motor pulls hard, so it must stay low.
    local steady=battery.method~=3 or belowLimit(w,"battery",battery.percent,reserve,2,5,now)
    local candidates={
        {key="rx",enabled=w.cfg.rxAlarm,value=w.data.rxLow and 0 or nil,threshold=0,tone=1400,twice=true},
        {key="height",enabled=w.cfg.heightAlarm,value=w.data.altitude,threshold=w.cfg.heightLimit,high=true,tone=1700},
        {key="battery",enabled=w.cfg.modelType==2 and w.cfg.batteryAlarm and steady,value=battery.percent,threshold=reserve,tone=1100},
    }
    for _,a in ipairs(candidates) do
        local value=a.value
        local state=w.alerts[a.key] or {};w.alerts[a.key]=state
        if Soar.finite(value) then
            local crossed=a.high and value>=a.threshold or (not a.high and value<=a.threshold)
            if crossed then state.active=true
            elseif (a.high and value<a.threshold-2) or (not a.high and value>a.threshold+2) then state.active=false end
            if a.enabled and crossed and now>=(state.nextDue or 0) and now>=(w.audioUntil or 0) then
                -- One short queued warning; native ETHOS remains the vario audio engine.
                if type(system.playTone)=="function" then
                    if a.twice then pcall(system.playTone,a.tone,150,50) end
                    local ok=pcall(system.playTone,a.tone,a.twice and 150 or 180,0)
                    if ok then
                        state.nextDue=now+w.cfg.alertInterval;w.audioUntil=now+0.7
                        -- Share only the actual tone's cooldown. An idle/disabled
                        -- instance must not reserve audio on every wakeup.
                        AUDIO_OWNER=w;w.audioOwnerAt=now
                    end
                end
            end
        end
    end
end
-- A display gate only: all polling, battery decisions, timers and alerts keep
-- running in unsupported widget areas. LCD metadata belongs to this instance,
-- and failed lookups retry at most once per second without requesting focus.
local function fullScreen(w,now)
    local state=w.screenState
    if not state then state={};w.screenState=state end
    if not state.lcdWidth and (not state.retryAt or now< (state.lastClock or now) or now>=state.retryAt) then
        state.retryAt=now+1
        local version=Soar.call(system.getVersion)
        if type(version)=="table" and Soar.finite(version.lcdWidth) and Soar.finite(version.lcdHeight)
            and version.lcdWidth>0 and version.lcdHeight>0 then
            state.lcdWidth,state.lcdHeight=version.lcdWidth,version.lcdHeight
        end
    end
    state.lastClock=now
    local width,height=Soar.call(lcd.getWindowSize)
    local valid=Soar.finite(width) and Soar.finite(height) and width>=1 and height>=1
    local mode=not state.lcdWidth and "unavailable"
        or (not valid or width~=state.lcdWidth or height~=state.lcdHeight) and "split" or "full"
    if mode~="full" and state.state~=mode then
        -- Discard the entire published frame before a notice can replace it.
        -- The renderer owns these roots; telemetry/history/session are separate.
        SoarRender.destroy(w)
    elseif mode=="full" and state.state~="full" then
        w.refresh=true
    end
    state.state=mode
    return mode=="full",valid and width or nil,valid and height or nil,mode
end
local function screenNotice(w,width,height,mode)
    if not width or not height then return end
    local function rgb(r,g,b) return Soar.call(lcd.RGB,r,g,b) or r*65536+g*256+b end
    local light=w.cfg.style==4
    Soar.call(lcd.color,light and rgb(246,244,236) or rgb(0,0,0))
    Soar.call(lcd.drawFilledRectangle,0,0,width,height)
    local padding=math.min(12,math.floor(width/16),math.floor(height/12))
    local availableWidth,availableHeight=width-2*padding,height-2*padding
    if availableWidth<1 or availableHeight<1 then return end
    local rows={"SoarDeck",mode=="unavailable" and "Screen size unavailable" or "Full screen required",
        mode=="unavailable" and "Retrying automatically" or "Use a full-screen widget area"}
    local fonts={FONT_M or FONT_STD or FONT_S or 0,FONT_S or FONT_STD or FONT_M or 0,FONT_XS or FONT_S or FONT_STD or 0}
    local minimum=math.huge
    for _,font in ipairs(fonts) do
        Soar.call(lcd.font,font)
        local _,h=Soar.call(lcd.getTextSize,"A")
        if Soar.finite(h) and h>0 then minimum=math.min(minimum,h) end
    end
    local count=math.min(3,math.floor((availableHeight+4)/(minimum+4)))
    if count<1 then return end
    if count==1 then rows={rows[2]} elseif count==2 then rows={rows[1],rows[2]} end
    local rowHeight=(availableHeight-(count-1)*4)/count
    for index=1,count do
        local text,selected,tw,th=rows[index]
        for _,font in ipairs(fonts) do
            Soar.call(lcd.font,font)
            local a,b=Soar.call(lcd.getTextSize,text)
            if Soar.finite(a) and Soar.finite(b) and a>=0 and b>0 and a<=availableWidth and b<=rowHeight then
                selected,tw,th=font,a,b;break
            end
        end
        if not selected then
            local font=fonts[#fonts]
            Soar.call(lcd.font,font)
            local clipped=text
            while #clipped>0 do
                local fitted=clipped==text and clipped or clipped.."..."
                local a,b=Soar.call(lcd.getTextSize,fitted)
                if Soar.finite(a) and Soar.finite(b) and a>=0 and b>0 and a<=availableWidth and b<=rowHeight then
                    text,selected,tw,th=fitted,font,a,b;break
                end
                clipped=clipped:sub(1,-2)
            end
        end
        if selected then
            Soar.call(lcd.font,selected)
            Soar.call(lcd.color,light and rgb(19,30,26) or rgb(244,247,251))
            Soar.call(lcd.drawText,math.floor((width-tw)/2),
                math.floor(padding+(index-1)*(rowHeight+4)+(rowHeight-th)/2),text,LEFT or 0)
        end
    end
end
local function wakeup(w)
    if not Soar.valid(w) then return end
    local now=Soar.now()
    if now<w.nextPoll and (not w.lastClock or now>=w.lastClock) then return end
    w.lastClock=now;w.nextPoll=now+0.1
    restoreUnread(w)
    if not Soar.valid(w) then return end
    if w.cfg.preview then preview(w,now) else poll(w,now) end
    if not Soar.valid(w) then return end
    SmartFuel.beep(w,now,w.smartFuel)
    updateImage(w,now);alarms(w,now)
    local supported,width,height=fullScreen(w,now)
    local visible=Soar.call(lcd.isVisible)
    if w.logDue and now>=w.logDue and supported and visible~=false and Soar.call(lcd.hasFocus)==true then
        w.logDue=nil;w.logVisible=true;w.refresh=true
    end
    -- Behind another page the plan is refreshed at most once per second, so
    -- the first frame on return is recent. Match visible builds to redraws.
    if supported and not w.logVisible then
        if visible~=false then
            if w.hiddenPlanAt then w.refresh=true end -- repaint at once after returning
            w.hiddenPlanAt=nil
            if w.paintWidth~=width or w.paintHeight~=height then
                w.paintWidth,w.paintHeight,w.refresh=width,height,true
            end
            if w.refresh or not w.lastRedraw or now<w.lastRedraw or now-w.lastRedraw>=0.2 then
                SoarRender.prepare(w,width,height)
            end
        elseif not w.hiddenPlanAt or now>=w.hiddenPlanAt or now<w.hiddenPlanAt-1 then
            w.hiddenPlanAt=now+1;SoarRender.prepare(w,width,height)
        end
    end
    -- A menu action result waits for this widget's own page, never over another widget.
    if w.actionProblem and visible~=false then local problem=w.actionProblem;w.actionProblem=nil;showMessage(problem) end
    if visible~=false and (not w.lastRedraw or now<w.lastRedraw or now-w.lastRedraw>=0.2 or w.refresh) then
        w.lastRedraw=now;w.refresh=false;Soar.invalidate()
    end
end
local function paint(w)
    if not Soar.valid(w) then return end
    local supported,width,height,mode=fullScreen(w,Soar.now())
    if not supported then screenNotice(w,width,height,mode)
    elseif w.logVisible then SoarRender.paintFlightLog(w,width,height)
    else SoarRender.paint(w) end
end
local function configureFields(w)
    if not Soar.valid(w) then return end
    -- Configure can precede the first wakeup when ETHOS skips read.
    restoreUnread(w)
    if not Soar.valid(w) then return end
    if w.cfg.batteryMethod~=4 then SoarBattery.holdForMenu(w.batteryState,batteryConfig(w),Soar.now()) end
    w.configGeneration=w.configGeneration+1
    local formGeneration,formModel=w.configGeneration,Soar.modelKey()
    local function current() return FormLifecycle.current(w,formGeneration,formModel,Soar.modelKey,Soar.valid) and not w.readOnly end
    local panel
    local bindings={}
    FormLifecycle.begin(w,formModel,function()
        for index=1,#bindings do bindings[index]=nil end
        w=nil
    end)
    local function refresh()
        -- One check for the whole form keeps a press within the ETHOS instruction limit.
        if not current() then return end
        for _,b in ipairs(bindings) do if b.field and type(b.field.enable)=="function" then b.field:enable(b.enabled()) end end
    end
    local function group(label)
        if type(form.addExpansionPanel)=="function" then panel=form.addExpansionPanel(label);if panel and type(panel.open)=="function" then panel:open(false) end end
    end
    local function line(label) return form.addLine(label,panel) end
    local function note(message)
        if type(form.addStaticText)=="function" then FormLifecycle.text(panel,message) end
    end
    local function bind(field,enabled) if enabled then bindings[#bindings+1]={field=field,enabled=enabled} end;return field end
    local function choose(label,key,choices,kind,enabled)
        -- Native choice IDs are integers, even when the engineering value is 2.5.
        local nativeChoices={};for index,choice in ipairs(choices) do nativeChoices[index]={choice[1],index} end
        return bind(form.addChoiceField(line(label),nil,nativeChoices,function()
            if not current() then return 1 end
            for index,choice in ipairs(choices) do if choice[2]==w.cfg[key] then return index end end
            return 1
        end,function(index)
            if current() and choices[index] and (not enabled or enabled()) then w.cfg[key]=choices[index][2];changed(w,kind);refresh() end
        end),enabled)
    end
    local function number(label,key,minimum,maximum,suffix,step,kind,enabled)
        local scale=(minimum%1~=0 or maximum%1~=0 or (step and step%1~=0)) and 10 or 1
        local function rounded(n) return math.floor(n*scale+0.5) end
        local f=form.addNumberField(line(label),nil,rounded(minimum),rounded(maximum),function() return current() and rounded(w.cfg[key]) or 0 end,function(v)
            if not current() or enabled and not enabled() then return end
            if key=="capacityMah" and v>0 and v<100 then v=w.cfg[key]==0 and 100 or 0 end
            w.cfg[key]=v/scale
            -- Keep the edited endpoint. normalise lowers critical if warning moves down.
            if key=="smartCritical" and v>=w.cfg.smartWarn then w.cfg.smartWarn=v+1 end
            changed(w,kind)
        end)
        if key=="capacityMah" and f and type(f.text)=="function" then
            f:text(function(v) return v==0 and "--" or tostring(v).." mAh" end)
        elseif suffix and f and type(f.suffix)=="function" then f:suffix(suffix) end
        if step and f and type(f.step)=="function" then f:step(rounded(step)) end
        if scale==10 and f and type(f.decimals)=="function" then f:decimals(1) end
        return bind(f,enabled)
    end
    local function boolean(label,key,kind,enabled)
        return bind(form.addBooleanField(line(label),nil,function() return current() and w.cfg[key] or false end,function(v)
            if current() and (not enabled or enabled()) then w.cfg[key]=v;changed(w,kind);refresh() end
        end),enabled)
    end
    local function source(key,label,kind,enabled)
        return bind(form.addSourceField(line(label),nil,function() if current() then return w.sources[key] end end,function(v)
            if current() and (not enabled or enabled()) then
                local source=Soar.selected(v)
                if not current() then return end
                SourcePersistence.selected(w,key)
                w.sources[key]=source
                if not current() then return end
                changed(w,kind);refresh()
            end
        end),enabled)
    end
    local function button(label,text,action)
        form.addButton(line(label),nil,{text=text,press=function() if current() then action() end end})
    end
    note("SoarDeck "..VERSION)
    if w.configError then note(w.configError);return end
    local sourceNotice=SourcePersistence.notice(w)
    if sourceNotice then note(sourceNotice) end
    if w.backupError then note("Backup not updated. Check storage.") end
    if w.storageNote then note(w.storageNote) end
    if w.restored then note(w.restored.missing>0 and "Setup restored from backup. Check the sources." or "Setup restored from backup.") end
    -- Tuning fields are built only on request. Each field adds native callbacks,
    -- and ETHOS 26.1.2 keeps those after Configure closes.
    local advanced=w.showAdvanced==true
    form.addBooleanField(line("Advanced settings"),nil,function() return current() and w.showAdvanced==true or false end,
        function(v) if current() then w.showAdvanced=v==true end end)
    note("Change applies when Configure reopens.")
    group("Model")
    choose("Model type","modelType",{{"Sailplane",1},{"Motor glider",2}},"power")
    local function motor() return w.cfg.modelType==2 end
    local function usesCounter() return motor() and (w.cfg.batteryMethod==1 or w.cfg.batteryMethod==4) end
    group("Sensor setup")
    local sensor,finish=SensorSetup.open(w,panel,current,function(key)
        return SourcePersistence.value(w,key,w.sources[key],formModel)
    end,function(changes)
        -- An explicit removal is false. An omitted field keeps its link.
        for key,source in pairs(changes) do w.sources[key]=source or nil end
        if changes.voltageSource~=nil or changes.currentSource~=nil or changes.consumptionSource~=nil then dropSmartFuel(w) end
        changed(w,changes.altitudeSource~=nil and "altitude" or changes.varioSource~=nil and "vario" or nil)
        refresh()
    end,{bind=bind,advanced=advanced,hint="ETHOS Telemetry: create Consumption from pack current.",
        active=function(key)
            if key=="varioSource" then return not w.cfg.derivedVario
            elseif key=="consumptionSource" then return usesCounter()
            elseif key=="percentSource" then return motor() and w.cfg.batteryMethod==2 end
            return motor()
        end,
        need=function(key)
            if key=="airspeedSource" then return w.cfg.showAirspeed
            elseif key=="groundspeedSource" then return w.cfg.showGroundspeed
            elseif key=="rxSource" then return w.cfg.rxAlarm or nil -- the alert needs it
            elseif key=="currentSource" then return w.cfg.batteryMethod==4 or not w.sources.motorSource or nil end
            return key=="altitudeSource" or key=="varioSource" or key=="voltageSource" or key=="consumptionSource"
                or key=="percentSource" or nil
        end,
        review=function()
            if not motor() then return "For motor battery sources, choose Model type: Motor glider." end
        end})
    sensor("altitudeSource","Altitude","altitude")
    sensor("varioSource","VSpeed","vario","active")
    sensor("airspeedSource","Pitot airspeed","airspeed")
    sensor("groundspeedSource","GPS ground speed","groundspeed")
    sensor("rxSource","RX voltage","rx1")
    sensor("rfSource","RF (RSSI / VFR)","rf")
    sensor("voltageSource","Pack voltage","pack","active")
    sensor("currentSource","Current","current","active")
    sensor("consumptionSource","Consumed mAh","used","active")
    sensor("percentSource","Battery %","percent","active")
    sensor("cellMinSource","Lowest cell voltage","cell","active own")
    sensor("txSource","TX voltage","custom")
    finish()
    group("Appearance")
    choose("Display style","style",{{"Deck",1},{"Classic",2},{"Thermal",3},{"Daylight",4}})
    choose("Units","unitMode",{{"Metric",1},{"Imperial",2}})
    choose("Image source","imageMode",{{"Selected model",1},{"Image file",2},{"Hidden",3}},"image")
    if type(form.addFileField)=="function" then
        bind(form.addFileField(line("Image file"),nil,"/bitmaps/models","image+ext",function() return current() and w.cfg.imageName or "" end,function(v) if current() then w.cfg.imageName=type(v)=="string" and v or "";changed(w,"image") end end),function() return w.cfg.imageMode==2 end)
    end
    local sensorNote="Sensors are chosen in Sensor setup."
    group("Altitude / vario")
    note(sensorNote)
    boolean("Derive vario from alt","derivedVario","vario")
    choose("Altitude reference","altitudeMode",{{"Relative to zero",1},{"Sensor altitude",2}},"reference")
    button("Zero altitude","Zero...",function() confirmAction(w,"Zero altitude?","Set the current altitude as launch reference on the ground.",zeroAltitude) end)
    source("resetSource","Zero altitude switch")
    choose("Vario scale","varioScale",{{"+/- 1.5 m/s",1.5},{"+/- 2.5 m/s",2.5},{"+/- 5 m/s",5},{"+/- 10 m/s",10}})
    if advanced then
        choose("Display damping","damping",{{"Fast (0.5 s)",0.5},{"Normal (1.5 s)",1.5},{"Calm (3 s)",3}},"vario")
        choose("Average period","avgSeconds",{{"5 seconds",5},{"10 seconds",10},{"20 seconds",20},{"30 seconds",30}},"vario")
        number("Data timeout","freshSeconds",1,10,"s",1,"ground")
    end
    group("History / extra fields")
    choose("History plot","historyKind",{{"Altitude",1},{"Vario",2}})
    choose("History window","historySeconds",{{"30 seconds",30},{"60 seconds",60},{"2 minutes",120},{"5 minutes",300}})
    boolean("Show pitot airspeed","showAirspeed")
    boolean("Show GPS ground speed","showGroundspeed")
    note("GPS ground speed is not pitot airspeed.")
    group("Motor battery")
    note(sensorNote)
    choose("Remaining from","batteryMethod",{{"Consumed mAh",1},{"Percent sensor",2},{"Voltage estimate",3},{"Smart Fuel",4}},"power",motor)
    choose("Chemistry","chemistry",{{"--",0},{"LiPo",1},{"LiHV",2},{"Li-ion",3},{"LiFe",4}},"power",motor)
    number("Capacity","capacityMah",0,100000,"mAh",50,"power",motor)
    local cells={{"--",0}}
    for n=1,16 do cells[#cells+1]={n.."S",n} end
    choose("Cells","cellCount",cells,"power",motor)
    if advanced then
        number("Idle current floor","idleCurrentFloor",0.3,1.5,"A",0.1,"power",usesCounter)
        note("Battery check: capacity may allow a higher idle current.")
        local function smart() return motor() and w.cfg.batteryMethod==4 end
        number("Smart warning","smartWarn",2,100,"%",1,nil,smart)
        number("Smart critical","smartCritical",1,99,"%",1,nil,smart)
    end
    button("Battery counter","Accept...",function() if motor() then acceptBattery(w) end end)
    note("Smart Fuel needs LiPo or LiHV, pack voltage, current and mAh.")
    note("Voltage estimate is approximate. Check a new battery.")
    group("Flight / motor")
    choose("Flight timer from","timerMode",{{"Flight switch / manual",1},{"ETHOS timer",2}})
    source("timerSource","ETHOS timer",nil,function() return w.cfg.timerMode==2 end)
    source("flightSource","Flight active switch","flight")
    choose("Flight start","flightStart",{{"Manual",1},{"Automatic",2},{"Height only",3}},"flight",function() return not flightSwitch(w) end)
    local function autoStart() return not flightSwitch(w) and w.cfg.flightStart~=1 end
    number("Autostart height","autoHeight",1,200,"m",1,"flight",autoStart)
    choose("Height direction","autoDirection",{{"Above launch",1},{"Below launch",2},{"Either direction",3}},"flight",autoStart)
    note("Automatic: motor 2 s or height 3 s. Height only: 3 s.")
    choose("Motor detection","motorMode",{{"Switch or current",1},{"Switch + throttle",2}},"ground",motor)
    local function throttleMode() return motor() and w.cfg.motorMode==2 end
    source("motorSource","Motor active switch","ground",motor)
    if advanced then
        number("Motor ON above","motorThreshold",-2048,2048,nil,1,"ground",motor)
        number("Motor current gate","motorCurrent",0.1,100,"A",0.1,"ground",function() return motor() and not throttleMode() end)
    end
    source("throttleSource","Throttle source",nil,throttleMode)
    if advanced then
        number("Throttle low (raw)","throttleLow",-2048,2048,nil,1,nil,throttleMode)
        number("Throttle high (raw)","throttleHigh",-2048,2048,nil,1,nil,throttleMode)
        number("Motor throttle above","throttleGate",1,99,"%",1,nil,throttleMode)
        number("Pack loss delay","endDelay",3,120,"s",1,"power")
    end
    button("New flight","Reset...",function() confirmAction(w,"New flight?","Clear flight/motor timers, peaks and plot. Battery consumption is kept.",newFlight) end)
    note("Motor OFF does not end a sailplane flight.")
    group("Flight log")
    local function logging() return w.cfg.logEnabled end
    boolean("Enable log","logEnabled","log")
    if advanced then number("Flight minimum","flightMinimum",10,3600,"s",5,nil,logging) end
    boolean("Auto-open log","autoLogEnabled","auto-log")
    if advanced then number("Extra log delay","autoLogDelay",0,120,"s",1,nil,function() return logging() and w.cfg.autoLogEnabled end) end
    button("Reset flight count","Reset...",function()
        if not logging() then return end
        confirmAction(w,"Reset flight count?","Clear the flight count and last flight for this model.",function(currentWidget)
            local safe,problem=groundSafe(currentWidget)
            if not safe then return false,problem end
            return SoarFlightLog.reset(currentWidget)
        end)
    end)
    note("Use the flight switch or Start flight / End flight in the widget menu.")
    group("Alerts")
    boolean("Low battery alert","batteryAlarm",nil,motor)
    number("Battery reserve","batteryReserve",1,90,"%",1,nil,motor)
    boolean("Low RX voltage alert","rxAlarm")
    number("RX voltage limit","rxLimit",3,10,"V",0.1,nil,function() return w.cfg.rxAlarm end)
    boolean("Height alert","heightAlarm")
    number("Height limit","heightLimit",10,10000,"m",10,nil,function() return w.cfg.heightAlarm end)
    if advanced then number("Repeat interval","alertInterval",5,600,"s",1) end
    note("Vario sound: ETHOS Special functions, Play vario.")
    note("Choose the same VSpeed source. Set a switch and silent centre.")
    note("Native vario audio runs independently of this screen.")
    group("Preview")
    boolean("Synthetic preview","preview","preview")
    note("Preview has no alarms, flight counting or real battery acceptance.")
    refresh()
end
local function menu(w)
    if not Soar.valid(w) then return {} end
    if w.cfg.batteryMethod~=4 then SoarBattery.holdForMenu(w.batteryState,batteryConfig(w),Soar.now()) end
    return FormLifecycle.relay({
        {"Zero altitude...",function() confirmAction(w,"Zero altitude?","Set launch reference while on the ground.",zeroAltitude) end},
        {(w.session.manual or w.session.auto) and "End flight" or "Start flight",function()
            if not Soar.valid(w) or w.cfg.preview or flightSwitch(w) or Soar.modelKey()~=w.modelKey then return end
            clearStart(w.session)
            w.session.lostSince=nil
            if w.session.auto then
                -- Ended by hand: no new automatic flight until the model has landed.
                w.session.auto,w.session.autoHold,w.session.manual=nil,true,false
            else
                w.session.manual=not w.session.manual
                if not w.session.manual then w.session.autoHold=true end
            end
            w.session.active=w.session.manual;w.lastPoll=Soar.now()
            if not w.session.manual and w.cfg.logEnabled and not w.readOnly and Soar.modelKey()==w.modelKey then
                SoarFlightLog.update(w,{flightKnown=true},false,w.lastPoll,0)
            end
            w.nextPoll=0
            Soar.invalidate()
        end},
        {"New flight...",function() confirmAction(w,"New flight?","Clear flight/motor timers and plot; keep battery consumption.",newFlight) end},
        {"Accept battery...",function() acceptBattery(w) end},
        {w.logVisible and "Dashboard" or "Flight log",function()
            if not Soar.valid(w) or Soar.modelKey()~=w.modelKey then return end
            if w.cfg.preview then showMessage("Flight log is unavailable in synthetic preview.");return end
            if not w.cfg.logEnabled or w.readOnly then showMessage("Enable Flight log in widget settings.");return end
            SoarFlightLog.get(w)
            w.logVisible=not w.logVisible;w.logDue=nil;w.refresh=true;w.nextPoll=0
            Soar.invalidate()
        end},
    }, true)
end
local function configure(w)
    return FormLifecycle.configure(w,configureFields,Soar.valid)
end
local function destroy(w)
    if not Soar.valid(w) then return end
    FormLifecycle.release(w)
    if AUDIO_OWNER==w then AUDIO_OWNER=nil end
    SmartFuel.beep(w,Soar.now())
    SoarFlightLog.suspend(w,false)
    w.sourceFallback,w.sourceReadModel=nil,nil
    w.destroyed=true
    SoarRender.destroy(w)
    w.bitmap=nil;w.history={};resetAverage(w);w.batteryState=nil
    w.smartFuel,w.smartInputs=nil,nil
    w.configGeneration=w.configGeneration+1
end
local function event(w,category,value)
    if not Soar.valid(w) or category~=EVT_KEY or type(value)~="number" then return false end
    local first=value==KEY_RTN_FIRST or value==KEY_EXIT_FIRST
    local release=value==KEY_RTN_BREAK or value==KEY_EXIT_BREAK
    local long=value==KEY_RTN_LONG or value==KEY_EXIT_LONG
    if not (first or release or long) or Soar.call(lcd.hasFocus)~=true then return false end
    local now=Soar.now()
    if first then w.logBackUntil=nil end
    if (release or long) and w.logBackUntil and now<=w.logBackUntil then
        if release then w.logBackUntil=nil end
        return true
    end
    w.logDue=nil
    if not w.logVisible then return false end
    w.logVisible=nil;w.refresh=true;w.nextPoll=0
    if not release then w.logBackUntil=now+10 end
    Soar.invalidate()
    return true
end
-- The small loader releases this file when the active model has no SoarDeck
-- widget. The RAM flight log is dropped then; only an unsaved count keeps it.
-- Callbacks that ETHOS still holds reach these shared tables, so the loader
-- reuses this copy instead of compiling a second one.
local LOADER={keepLoaded=function() return not SoarFlightLog.release() end}
FormLifecycle.loader,Soar.loader=LOADER,LOADER
-- ETHOS calls init() without arguments. The small loader passes its own
-- register function so this complete file can also be loaded on demand.
local function init(register)
    local spec={key="SoarDk",name="SoarDeck",create=create,read=read,write=write,
        configure=configure,wakeup=wakeup,paint=paint,menu=menu,event=event,destroy=destroy,persistent=true,title=false}
    if type(register)=="function" then register(spec,LOADER) else system.registerWidget(spec) end
end
return {init=init}
