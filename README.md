# VendorCheck

An add-on for World of Warcraft: Forever. When you open a vendor, it lists the things in
your bags that are worth selling there, and sells only what you click.

## What it lists

- Soulbound items with a vendor price
- Items whose auction price is no more than a set percentage above the vendor price
- Items whose total auction value, across all you hold, is under a minimum you choose

Items you could disenchant for something near the vendor price are marked.

## What it protects

- Items a current quest asks for are shown with a quest mark and have no Sell button
- Kinds of item you tick under **Never list**: tools and fishing poles, reagents,
  consumables, crafting materials, weapons, armour, recipes, ammunition and bags, most
  with subcategories
- Anything you cross off is never listed again
- Items better than blue are only listed when soulbound
- Unbound items not seen at auction for more than three days are not listed
- **Sell these** asks for a second click, and only the rows on screen are sold

**Nothing is ticked at first.** Tools, ammunition and reagents can be listed like
anything else until you tick them.

**Soulbound gear is listed, including spare sets you may want to keep.** Cross off
anything you want to keep, and check the list before selling. The vendor's buyback tab
holds recent sales if you make a mistake.

## Per character

Each character keeps its own settings, ignored items and **Never list** ticks. To start
one from another, choose it under **Copy settings from** at the top of the options page
and press **Copy** twice. A character appears there once it has logged in with VendorCheck.

## Requirements

- [Auctionator](https://www.curseforge.com/wow/addons/auctionator) (required), with a recent scan
- [Disenchant Buddy](https://www.curseforge.com/wow/addons/disenchantbuddy) (optional): better disenchant values
- [Questie](https://www.curseforge.com/wow/addons/questie) (optional): shows its quest tooltip on the quest mark

## Install

Install it with the CurseForge app, or unzip a release into `World of Warcraft/_forever_/Interface/AddOns/` so that you have
`AddOns/VendorCheck/VendorCheck.toc`.

## Use

Open any vendor. `/vcheck` shows whether anything qualifies, and `/vcheck options` opens
the settings.

## Limits

- Used in game on the English client only.
- Auction fees are not counted when comparing prices.

## Development

```
lua5.1 tests/test_vendorcheck.lua VendorCheck.lua
python3 build.py
```

## Credits and licence

Written with Claude Code assistance. Released under the MIT licence (see `LICENSE`).
