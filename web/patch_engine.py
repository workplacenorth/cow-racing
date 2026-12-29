"""Lets the web page turn the game sideways on a phone that is held upright.

The page sets window.cowRacing.turned, and turns the canvas with CSS. The engine has to swap width
and height, and work out where a finger is, to match. Stops the build if the engine has changed."""
import sys

path = sys.argv[1]
code = open(path, encoding="utf-8").read()
PAGE = "(window.cowRacing||{})"
for old, new in [
    ("width=Math.floor(window.innerWidth*scale);height=Math.floor(window.innerHeight*scale)",
     f"const turned={PAGE}.turned;width=Math.floor((turned?window.innerHeight:window.innerWidth)*scale);"
     "height=Math.floor((turned?window.innerWidth:window.innerHeight)*scale)"),
    ("const x=(evt.clientX-rect.x)*rw;",
     f"if({PAGE}.turned)return[(evt.clientY-rect.y)*canvas.width/rect.height,(rect.right-evt.clientX)*canvas.height/rect.width];"
     "const x=(evt.clientX-rect.x)*rw;"),
    ("GodotDisplayScreen.hidpi?window.devicePixelRatio||1:1",
     f"GodotDisplayScreen.hidpi?Math.min(window.devicePixelRatio||1,{PAGE}.touch?2:9):1"),
]:
    if code.count(old) != 1:
        sys.exit(f"engine.js has changed, cannot find: {old}")
    code = code.replace(old, new)
open(path, "w", encoding="utf-8").write(code)
