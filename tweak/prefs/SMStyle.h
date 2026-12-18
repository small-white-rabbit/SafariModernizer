#import <UIKit/UIKit.h>

// Palette: near-black cards with one mint accent in dark mode, white cards
// and a deep teal accent in light mode.
UIColor *SMAccent(void);        // switches, links, nav buttons
UIColor *SMAccentBright(void);  // always the bright mint (for use on the dark banner)
UIColor *SMPageColor(void);
UIColor *SMCardColor(void);
UIColor *SMEdgeColor(void);
UIColor *SMSubColor(void);

// Dark hero card shown at the top of the main page. Its view classes are
// created at runtime (see SMStyle.m), so they are reached through C functions.
void SMRegisterStyleClasses(void);
Class SMBannerViewClass(void);
void SMBannerConfigure(UIView *banner, CGRect frame);
CGFloat SMBannerHeightForWidth(CGFloat width);
