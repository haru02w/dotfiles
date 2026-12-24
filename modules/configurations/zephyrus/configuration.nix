{ den, ... }:
{
  den.aspects.zephyrus = {
    includes = [
      (den.batteries.vm-autologin "haru02w")
      den.aspects.desktop
      den.aspects.kanata
    ];
    nixos = { };
    provides.to-users.homeManager = _: {
      wayland.windowManager.mango.settings = {
        # eDP-1 at origin (scale 1.25 -> logical 1536x864); Samsung to its right, top-aligned at x:1536,y:0.
        monitor_rule = [
          "make:Samsung Electric Company,model:C27F390,serial:HX5NA00324,x:1536,y:0"
          "name:^eDP-1$,width:1920,height:1080,refresh:60,x:0,y:0,scale:1.25"
        ];
        bind = [ "NONE,XF86Launch1,spawn,rog-control-center" ];
        bindl = [
          "NONE,XF86KbdBrightnessUp,spawn,asusctl leds next"
          "NONE,XF86KbdBrightnessDown,spawn,asusctl leds prev"
          "NONE,XF86Launch4,spawn,asusctl profile next"
        ];
      };
    };
  };
}
