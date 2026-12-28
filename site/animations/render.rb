# frozen_string_literal: true

# Draws resources/login-flow.gif from login-flow.html. It needs chromium, ffmpeg
# and the network, for the fonts. From the root of the repository:
#
#   ruby site/animations/render.rb
require "json"
require "open3"
require "tmpdir"

PAGE = "file://#{File.expand_path('login-flow.html', __dir__)}".freeze
TARGET = File.expand_path("../../resources/login-flow.gif", __dir__)

def run(*command)
  output, errors, status = Open3.capture3(*command)
  status.success? ? output : abort("#{command.first} failed:\n#{errors}")
end

Dir.mktmpdir do |dir|
  chromium = ["chromium", "--headless=new", "--disable-gpu", "--hide-scrollbars",
              "--window-size=1596,757", "--virtual-time-budget=8000",
              "--user-data-dir=#{dir}/profile"]

  # The page writes in its title how many seconds each frame stays.
  seconds = JSON.parse(run(*chromium, "--dump-dom", "#{PAGE}#0")[%r{<title>(.+?)</title>}, 1])

  list = seconds.each_with_index.map do |duration, index|
    run(*chromium, "--screenshot=#{dir}/#{index}.png", "#{PAGE}##{index}")
    "file '#{dir}/#{index}.png'\nduration #{duration}\n"
  end
  File.write("#{dir}/frames.txt", list.join)

  run("ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", "#{dir}/frames.txt",
      "-filter_complex",
      "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none",
      "-fps_mode", "passthrough", "-final_delay", (seconds.last * 100).to_i.to_s, TARGET)
end

puts "#{TARGET}: #{File.size(TARGET) / 1024} KB"
