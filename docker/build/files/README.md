# Configuration Files

These files are copied from `../files/` and are included in the Docker build context.

To update these files:
1. Edit the source files in `../files/`
2. Copy them here: `cp ../files/* ./`
3. Commit both directories

These files are:
- `.bashrc.restricted` - Restricted shell configuration
- `settings.json` - VS Code machine settings (lockdown)
- `product.json` - VS Code product configuration (disables marketplace)
- `custom.css` - CSS to hide UI elements
- `state.vscdb` - VS Code global storage state database (seeded on startup)
