# Option parity for the non-kit features

{"range": 0, "default": 1, "list": 3, "unmatched": 124}

Modules with CreateTargets: 12, of which 10 have our Targets block.

## Shaders (BwShaders)
- list: 'Weather' cat Clear/Cloudy/Overcast/Fog/Rain/Thunderstorm/Superstorm/Snow mine Clear/Cloudy/Overcast/Fog/Storm (BwShadersWeather) L626

## Chams (BwChams)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page
- list: 'Style' cat Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines/Hex mine Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines (BwChamsStyle) L792

## ESP (BwEsp)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page

## Block-In (BwBlockIn)
- list: 'Mode' cat On bind/When near mine Legit/Blatant (BwBlockInPlacement) L928
- default: 'Mode' cat On bind mine Legit (BwBlockInPlacement)
