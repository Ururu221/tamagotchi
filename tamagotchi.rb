require 'sinatra'
require 'json'

set :port, 4567
set :bind, 'localhost'

# ─── Стан петика ──────────────────────────────────────────────
$pet = {
  name:        "Піксель",
  hunger:      40,   # 0–100, чим більше — тим голодніший (погано)
  energy:      80,   # 0–100, чим більше — тим бадьоріший (добре)
  mood:        70,   # 0–100, чим більше — тим щасливіший (добре)
  age:         0,    # хвилини життя
  alive:       true,
  last_update: Time.now
}

# ─── Логіка часу ──────────────────────────────────────────────
def tick!
  now     = Time.now
  elapsed = (now - $pet[:last_update]).to_i   # секунди
  secs    = elapsed

  if secs > 0 && $pet[:alive]
    # Кожні 10 секунд — -1 до енергії та настрою, +1 до голоду
    ticks = secs / 10

    if ticks > 0
      $pet[:hunger] = [($pet[:hunger] + ticks * 1), 100].min
      $pet[:energy] = [($pet[:energy] - ticks * 1),   0].max
      $pet[:mood]   = [($pet[:mood]   - ticks * 1),   0].max
      $pet[:age]    += ticks

      $pet[:last_update] = now

      # Смерть якщо критичні значення
      if $pet[:hunger] >= 100 || $pet[:energy] <= 0
        $pet[:alive] = false
      end
    end
  end
end

def status_json
  tick!
  {
    name:    $pet[:name],
    hunger:  $pet[:hunger],
    energy:  $pet[:energy],
    mood:    $pet[:mood],
    age:     $pet[:age],
    alive:   $pet[:alive]
  }.to_json
end

# ─── Маршрути ─────────────────────────────────────────────────
get '/' do
  send_file File.join(File.dirname(__FILE__), 'tamagotchi.html')
end

get '/status' do
  content_type 'application/json'
  headers 'Access-Control-Allow-Origin' => '*'
  status_json
end

post '/feed' do
  content_type 'application/json'
  headers 'Access-Control-Allow-Origin' => '*'
  tick!
  return { ok: false, msg: "#{$pet[:name]} вже не з нами... 💀" }.to_json unless $pet[:alive]

  $pet[:hunger] = [$pet[:hunger] - 30, 0].max
  $pet[:mood]   = [$pet[:mood]   + 5, 100].min
  { ok: true, msg: "Ням-ням! 😋 Голод зменшився.", pet: JSON.parse(status_json) }.to_json
end

post '/play' do
  content_type 'application/json'
  headers 'Access-Control-Allow-Origin' => '*'
  tick!
  return { ok: false, msg: "#{$pet[:name]} вже не з нами... 💀" }.to_json unless $pet[:alive]
  return { ok: false, msg: "Занадто втомлений для гри 😴 Дай поспати!" }.to_json if $pet[:energy] < 15

  $pet[:mood]   = [$pet[:mood]   + 25, 100].min
  $pet[:energy] = [$pet[:energy] - 20,   0].max
  $pet[:hunger] = [$pet[:hunger] + 10, 100].min
  { ok: true, msg: "Ура! Граємось! 🎮 Настрій +25", pet: JSON.parse(status_json) }.to_json
end

post '/sleep' do
  content_type 'application/json'
  headers 'Access-Control-Allow-Origin' => '*'
  tick!
  return { ok: false, msg: "#{$pet[:name]} вже не з нами... 💀" }.to_json unless $pet[:alive]

  $pet[:energy] = [$pet[:energy] + 50, 100].min
  $pet[:mood]   = [$pet[:mood]   + 10, 100].min
  { ok: true, msg: "Зzzz... 💤 Енергія відновлена!", pet: JSON.parse(status_json) }.to_json
end

post '/reset' do
  content_type 'application/json'
  headers 'Access-Control-Allow-Origin' => '*'
  $pet = {
    name:        "Піксель",
    hunger:      40,
    energy:      80,
    mood:        70,
    age:         0,
    alive:       true,
    last_update: Time.now
  }
  { ok: true, msg: "🥚 Народився новий Піксель!", pet: JSON.parse(status_json) }.to_json
end
