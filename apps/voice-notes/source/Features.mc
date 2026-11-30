import Toybox.Lang;

// Switches for features that are built but not offered yet.
(:background)
module Features {
    // Upload over the watch's LTE when no phone is connected. Off because LTE uploads do not work
    // yet: enableConnection reports connected, but every request ends in -1004 (README, "Open
    // questions"). The code path stays; to offer it again, set this to true and restore the
    // useLte entry in resources/settings/settings.xml. Debug builds can still force the route
    // from MENU, "Upload via LTE".
    const LTE = false;
}
