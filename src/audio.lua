-- Efeitos mono sintetizados uma vez. O volume global pertence às configurações do jogo.
local audio, sounds = {}, {}
local rate = 32000
local tau = 2 * math.pi
local sin, exp = math.sin, math.exp

-- Pulsos curtos filtrados, com uma fundamental suave para arredondar o timbre.
local function note(wave, offset, key, length, gain)
    local step = 440 * 2 ^ ((key - 69) / 12) / rate
    local start, count = math.floor(rate * offset), math.floor(rate * length)
    local filter = 0
    for i = 1, count do
        local phase = (i * step) % 1
        local pulse = phase < 0.35 and 0.65 or -0.35
        filter = filter + 0.35 * (pulse - filter)
        local envelope = math.min(1, i / 80, (count - i) / 1100) * exp(-1.4 * i / count)
        local sample = (filter + 0.46 * sin(tau * phase)) * gain * envelope
        wave[start + i] = (wave[start + i] or 0) + sample
    end
end

-- Um toque na madeira combina o impacto áspero com três ressonâncias desiguais.
local function knock(wave, offset, pitch, gain)
    local start = math.floor(rate * offset)
    local noise = love.math.newRandomGenerator(pitch)
    for i = 1, math.floor(rate * 0.16) do
        local t = i / rate
        local phase = tau * pitch * t
        local sample = 0.46 * sin(phase) * exp(-40 * t)
            + 0.34 * sin(phase * 2.48) * exp(-73 * t)
            + 0.22 * sin(phase * 4.16) * exp(-108 * t)
            + 0.31 * (noise:random() * 2 - 1) * exp(-390 * t)
        wave[start + i] = (wave[start + i] or 0) + gain * sample * math.min(1, i / 20)
    end
end

local function render(length, compose)
    local wave = {}
    compose(wave)
    local count = math.floor(rate * length)
    local data = love.sound.newSoundData(count, rate, 16, 1)
    for i = 1, count do
        data:setSample(i - 1, math.max(-1, math.min(1, wave[i] or 0)))
    end
    return love.audio.newSource(data, "static")
end

local function phrase(keys, step, length)
    return render((#keys - 1) * step + length, function(wave)
        for i, key in ipairs(keys) do
            note(wave, (i - 1) * step, key, length, 0.22)
        end
    end)
end

function audio.init()
    if sounds.move or not love.audio or not love.sound then return end
    sounds.select = phrase({69, 74}, 0.045, 0.10)
    sounds.back = phrase({69, 62}, 0.05, 0.11)
    sounds.start = phrase({62, 69, 74, 76}, 0.075, 0.21)
    sounds.shop = phrase({81, 86, 90}, 0.055, 0.20)
    sounds.win = phrase({62, 66, 69, 74, 78, 81, 86}, 0.085, 0.33)
    sounds.loss = phrase({69, 65, 61, 50}, 0.135, 0.38)
    sounds.draw = phrase({62, 69, 67, 62}, 0.10, 0.26)
    sounds.move = render(0.19, function(wave)
        knock(wave, 0, 510, 0.24)
        knock(wave, 0.023, 322, 0.79)
    end)
    sounds.capture = render(0.23, function(wave)
        knock(wave, 0, 445, 0.66)
        knock(wave, 0.064, 237, 0.92)
    end)
    sounds.check = render(0.35, function(wave)
        knock(wave, 0, 322, 0.67)
        note(wave, 0.04, 73, 0.12, 0.27)
        note(wave, 0.13, 79, 0.22, 0.26)
    end)
end

function audio.play(event)
    local sound = sounds[event]
    if sound then
        sound:stop()
        sound:play()
    end
end

return audio
