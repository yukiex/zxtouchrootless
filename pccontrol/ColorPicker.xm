#include "ColorPicker.h"
#include "Screen.h"
#import <CoreGraphics/CoreGraphics.h>
#import <mach/mach.h>

#define COLOR_SEARCHER_SEARCH_SINGLE_POINT 1
#define COLOR_SEARCHER_SEARCH_MULTI_POINT 2
#define COLOR_PICKER_MULTI_MAX_POINTS 1000

NSDictionary* getRGBFromRawData(UInt8 *eventData, NSError **error)
{
    NSArray *data = [[NSString stringWithFormat:@"%s", eventData] componentsSeparatedByString:@";;"];
    if ([data count] < 2)
    {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to pick color. The data format should be \"x;;y\"\r\n"}];
        return @{@"blue": @(-1), @"red": @(-1), @"green": @(-1)};
    }
    CGImageRef screen = [Screen createScreenShotCGImageRef];
    if (!screen) {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999
                                userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to capture screenshot for color picker.\r\n"}];
        return nil;
    }

    int x = [data[0] intValue];
    int y = [data[1] intValue];

    NSDictionary* result = [ColorPicker colorAtPositionFromCGImage:screen x:x andY:y];

    CGImageRelease(screen);
    return result;

}


NSString* getRGBMultiFromRawData(UInt8 *eventData, NSError **error)
{
    NSArray *data = [[NSString stringWithFormat:@"%s", eventData] componentsSeparatedByString:@";;"];
    if ([data count] < 1)
    {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to pick colors. The data format should be \"count;;x1;;y1;;x2;;y2;;...\"\r\n"}];
        return @"";
    }
    int count = [data[0] intValue];
    if (count <= 0 || count > COLOR_PICKER_MULTI_MAX_POINTS || [data count] < (NSUInteger)(1 + count * 2))
    {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;Unable to pick colors. Count should be between 1 and %d and followed by count pairs of x;;y. Your count: %d\r\n", COLOR_PICKER_MULTI_MAX_POINTS, count]}];
        return @"";
    }

    NSMutableArray *points = [NSMutableArray arrayWithCapacity:count];
    for (int i = 0; i < count; i++)
    {
        int x = [data[1 + i * 2] intValue];
        int y = [data[2 + i * 2] intValue];
        [points addObject:@[@(x), @(y)]];
    }

    CGImageRef screen = [Screen createScreenShotCGImageRef];
    if (!screen) {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999
                                userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to capture screenshot for color picker.\r\n"}];
        return @"";
    }

    NSString *result = [ColorPicker colorsAtPositionsFromCGImage:screen points:points];
    CGImageRelease(screen);
    if (!result)
    {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999
                                userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to pick colors. Internal error!\r\n"}];
        return @"";
    }
    return result;
}

NSString* searchRGBFromRawData(UInt8 *eventData, NSError **error)
{
    NSArray *data = [[NSString stringWithFormat:@"%s", eventData] componentsSeparatedByString:@";;"];
    
    int searchType = [data[0] intValue];
    
    if (searchType == COLOR_SEARCHER_SEARCH_SINGLE_POINT || searchType == COLOR_SEARCHER_SEARCH_MULTI_POINT)
    {
        
        if ([data count] < (NSUInteger)(searchType == COLOR_SEARCHER_SEARCH_MULTI_POINT ? 13 : 12))
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to search color. The data format should be \"searchtype;;x;;y;;width;;height;;redMin;;redMax;;greenMin;;greenMax;;blueMin;;blueMax;;skip[;;limit for searchtype 2]\"\r\n"}];
            return @"";
        }
        CGImageRef screen = [Screen createScreenShotCGImageRef];

        if (!screen)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to search color. Internal error! Screenshot is null.\r\n"}];
            return @"";
        }

        size_t screenWidth = CGImageGetWidth(screen);
        size_t screenHeight = CGImageGetHeight(screen);


        int x = [data[1] intValue];
        int y = [data[2] intValue];
        int width =  [data[3] intValue];
        int height =  [data[4] intValue];
        int redMin = [data[5] intValue];
        int redMax = [data[6] intValue];
        int greenMin =  [data[7] intValue];
        int greenMax =  [data[8] intValue];
        int blueMin =  [data[9] intValue];
        int blueMax =  [data[10] intValue];
        int skip =  [data[11] intValue];
        int limit = (searchType == COLOR_SEARCHER_SEARCH_MULTI_POINT) ? [data[12] intValue] : 0;

        if (x > screenWidth)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;The range of the x coordinate should be less than the width of your screen. The width of your screen is %d. Your x: %d\r\n", screenWidth, x]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }
        if (y > screenHeight)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;The range of the y coordinate should be less than the height of your screen. The height of your screen is %d. Your y: %d\r\n", screenHeight, y]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }
        if (redMax < 0 || redMin < 0 || redMax > 255 || redMin > 255 || redMax < redMin)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;Max red rgb and min reb rgb should <= 255  && >= 0 and max red rgb should be <= red min rgb. You redMax: %d, redMin: %d\r\n", redMax, redMin]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }
        if (greenMax < 0 || greenMin < 0 || greenMax > 255 || greenMin > 255 || greenMax < greenMin)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;Max green rgb and min green rgb should <= 255 && >= 0 and max green rgb should be <= green min rgb. You greenMax: %d, greenMin: %d\r\n", greenMax, greenMin]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }
        if (blueMax < 0 || blueMin < 0 || blueMax > 255 || blueMin > 255 || blueMax < blueMin)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;Max blue rgb and min blue rgb should <= 255 && >= 0  and max blue rgb should be <= blue min rgb. You blueMax: %d, blueMin: %d\r\n", blueMax, blueMin]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }
        if (skip < 0)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"-1;;Skip cannot be negative\r\n", skip]}];
            NSLog(@"com.zjx.springboard: %@", *error);
            CGImageRelease(screen);
            return @"";
        }

        if (x < 0)
        {
            width += x;
            x = 0;
        }
        if (y < 0)
        {
            height += y;
            y = 0;
        }
        if (width <= 0 || x + width > screenWidth)
        {
            width = screenWidth - x;
        }    
        if (height <= 0 || y + height > screenHeight)
        {
            height = screenHeight - y;
        }
    
        NSString *result;
        if (searchType == COLOR_SEARCHER_SEARCH_MULTI_POINT)
        {
            result = [ColorPicker searchRGBMultiFromCGImageRef:screen region:CGRectMake(x, y, width, height) redMin:redMin redMax:redMax greenMin:greenMin greenMax:greenMax blueMin:blueMin blueMax:blueMax skip:skip limit:limit];
        }
        else
        {
            result = [ColorPicker searchRGBFromCGImageRef:screen region:CGRectMake(x, y, width, height) redMin:redMin redMax:redMax greenMin:greenMin greenMax:greenMax blueMin:blueMin blueMax:blueMax skip:skip];
        }
        CGImageRelease(screen);
        if (!result)
        {
            *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to search color. Internal error!\r\n"}];
            return @"";
        }

        return result;
    }
    else
    {
        *error = [NSError errorWithDomain:@"com.zjx.zxtouchsp" code:999 userInfo:@{NSLocalizedDescriptionKey:@"-1;;Unable to search color. Unknown search color task type.\r\n"}];
        NSLog(@"com.zjx.springboard: %@", *error);
        return nil;
    }
}



// Render a region of img into a newly malloc'ed RGBA buffer (4 bytes per
// pixel, row 0 is the top of the region, same layout searchRGBFromCGImageRef
// reads). Caller frees the buffer. Returns NULL on failure.
static unsigned char *renderImageRegionToBuffer(CGImageRef img, CGRect region, int width, int height)
{
    if (width <= 0 || height <= 0)
    {
        return NULL;
    }
    CGImageRef imageRef = CGImageCreateWithImageInRect(img, region);
    if (!imageRef)
    {
        return NULL;
    }
    int bytesPerRow = 4 * width;
    size_t totalBufferBytes = (size_t)bytesPerRow * (size_t)height;
    unsigned char *buffer = (unsigned char *)malloc(totalBufferBytes);
    if (!buffer)
    {
        CGImageRelease(imageRef);
        return NULL;
    }
    memset(buffer, 0, totalBufferBytes);

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGBitmapInfo bitmapInfo = kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
    CGContextRef context = CGBitmapContextCreate(buffer, width, height, 8, bytesPerRow, colorSpace, bitmapInfo);
    CGColorSpaceRelease(colorSpace);
    if (!context)
    {
        free(buffer);
        CGImageRelease(imageRef);
        return NULL;
    }
    CGContextDrawImage(context, CGRectMake(0.f, 0.f, width, height), imageRef);
    CGImageRelease(imageRef);
    CGContextRelease(context);
    return buffer;
}

@implementation ColorPicker
{

}

+ (NSDictionary *)colorAtPositionFromCGImage:(CGImageRef)img x:(int)x andY:(int)y {
    CGRect sourceRect = CGRectMake(x, y, 1.f, 1.f);
    CGImageRef imageRef = CGImageCreateWithImageInRect(img, sourceRect);
    
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    unsigned char *buffer = (unsigned char *)malloc(4);
    CGBitmapInfo bitmapInfo = kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
    CGContextRef context = CGBitmapContextCreate(buffer, 1, 1, 8, 4, colorSpace, bitmapInfo);
    CGColorSpaceRelease(colorSpace);
    CGContextDrawImage(context, CGRectMake(0.f, 0.f, 1.f, 1.f), imageRef);
    CGImageRelease(imageRef);
    CGContextRelease(context);
    
    unsigned char r = buffer[0];
    unsigned char g = buffer[1];
    unsigned char b = buffer[2];

    free(buffer);
    return @{@"blue": @(b), @"red": @(r), @"green": @(g)};
}

/*
+ (NSDictionary*) getRgbFromMat:(Mat)img x:(int)x y:(int)y {
    //NSLog(@"com.zjx.springboard: height: %d, width: %d, channels: %d. scale: %f", img.rows, img.cols, img.channels(), [Screen getScale]);

    Vec3b intensity = img.at<Vec3b>(y, x);
    // Don't know why. This version of opencv stores read at [0] rather than [2]
    unsigned char blue = intensity.val[0];
    unsigned char green = intensity.val[1];
    unsigned char red = intensity.val[2];
    //NSLog(@"com.zjx.springboard: blue: %u, green: %u, red: %u.", blue, green, red);

    NSDictionary *result = @{@"blue": @(blue), @"red": @(red), @"green": @(green)};
    return result;
}
*/

/*
+ (NSString*) searchRGBFromMat:(Mat)img region:(CGRect)region redMin:(int)redMin redMax:(int)redMax greenMin:(int)greenMin greenMax:(int)greenMax blueMin:(int)blueMin blueMax:(int)blueMax skip:(int)skip {
    //NSLog(@"com.zjx.springboard: image height: %d, width: %d, channels: %d. scale: %f. Rect: %@. skip: %d. redSearch: (%d, %d), greenSearch: (%d, %d), blueSearch: (%d, %d)", img.rows, img.cols, img.channels(), [Screen getScale], NSStringFromCGRect(region), skip, redMin, redMax, greenMin, greenMax, blueMin, blueMax);
    
    int x = region.origin.x;
    int y = region.origin.y;

    int width = region.size.width;
    int height = region.size.height;

    int searchMaxX = x + width;
    int searchMaxY = y + height;

    for (int currentY = y; currentY <= searchMaxY; currentY += skip + 1)
    {
        for (int currentX = x; currentX <= searchMaxX; currentX += skip + 1)
        {
            Vec3b intensity = img.at<Vec3b>(currentY, currentX);
            unsigned char blue = intensity.val[0];
            unsigned char green = intensity.val[1];
            unsigned char red = intensity.val[2];

            //NSLog(@"com.zjx.springboard: x: %d, y: %d, blue: %u, green: %u, red: %u.", currentX, currentY, blue, green, red);
            if (red >= redMin && red <= redMax && green >= greenMin && green <= greenMax && blue >= blueMin && blue <= blueMax)
            {
                return [NSString stringWithFormat:@"%d;;%d;;%d;;%d;;%d", currentX, currentY, red, green, blue];
            }
        }
    }

    return @"-1;;-1;;-1";
}
*/

+ (NSString*)searchRGBFromCGImageRef:(CGImageRef)img region:(CGRect)region redMin:(int)redMin redMax:(int)redMax greenMin:(int)greenMin greenMax:(int)greenMax blueMin:(int)blueMin blueMax:(int)blueMax skip:(int)skip {
    int x = region.origin.x;
    int y = region.origin.y; 
    
    int width = region.size.width;
    int height = region.size.height;

    CGImageRef imageRef = CGImageCreateWithImageInRect(img, region);
    
    int bytesPerElement = 4;
    int bytesPerRow = bytesPerElement * width;
    int totalBufferBytes = bytesPerRow * height;

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();

    unsigned char *buffer = (unsigned char *)malloc(totalBufferBytes);
    memset(buffer, 0, totalBufferBytes);

    CGBitmapInfo bitmapInfo = kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
    CGContextRef context = CGBitmapContextCreate(buffer, width, height, 8, bytesPerRow, colorSpace, bitmapInfo);
    CGColorSpaceRelease(colorSpace);
    CGContextDrawImage(context, CGRectMake(0.f, 0.f, width, height), imageRef);
    CGImageRelease(imageRef);
    CGContextRelease(context);
    
    for (int currentY = 0; currentY < height; currentY += skip + 1)
    {
        for (int currentX = 0; currentX < width; currentX += skip + 1)
        {
            int baseAddress = (currentY * width + currentX) * 4;

            if (baseAddress >= totalBufferBytes-3)
            {
                NSLog(@"com.zjx.springboard: cannot search rgb from cgimage. Internal error. start coordinate on img: (%d, %d). current coordinate: (%d, %d), baseaddress: %d, totalBufferBytes: %d", x, y, currentX, currentY, baseAddress, totalBufferBytes);
                return @"-1;;-1;;-1;;-1;;-1";
            }

            unsigned char red = buffer[baseAddress];
            unsigned char green = buffer[baseAddress+1];
            unsigned char blue = buffer[baseAddress+2];


            //NSLog(@"com.zjx.springboard: x: %d, y: %d, blue: %u, green: %u, red: %u.", currentX, currentY, blue, green, red);
            if (red >= redMin && red <= redMax && green >= greenMin && green <= greenMax && blue >= blueMin && blue <= blueMax)
            {
                free(buffer);
                return [NSString stringWithFormat:@"%d;;%d;;%d;;%d;;%d", x+currentX, y+currentY, red, green, blue];
            }
        }
    }
    

    free(buffer);
    return @"-1;;-1;;-1;;-1;;-1";
}





+ (NSString *)colorsAtPositionsFromCGImage:(CGImageRef)img points:(NSArray *)points {
    int width = (int)CGImageGetWidth(img);
    int height = (int)CGImageGetHeight(img);
    unsigned char *buffer = renderImageRegionToBuffer(img, CGRectMake(0, 0, width, height), width, height);
    if (!buffer)
    {
        return nil;
    }

    NSMutableString *result = [NSMutableString string];
    for (NSUInteger i = 0; i < [points count]; i++)
    {
        int x = [points[i][0] intValue];
        int y = [points[i][1] intValue];
        if (i > 0)
        {
            [result appendString:@";;"];
        }
        if (x < 0 || x >= width || y < 0 || y >= height)
        {
            [result appendString:@"-1;;-1;;-1"];
            continue;
        }
        size_t baseAddress = ((size_t)y * (size_t)width + (size_t)x) * 4;
        [result appendFormat:@"%d;;%d;;%d", buffer[baseAddress], buffer[baseAddress + 1], buffer[baseAddress + 2]];
    }

    free(buffer);
    return result;
}

+ (NSString*)searchRGBMultiFromCGImageRef:(CGImageRef)img region:(CGRect)region redMin:(int)redMin redMax:(int)redMax greenMin:(int)greenMin greenMax:(int)greenMax blueMin:(int)blueMin blueMax:(int)blueMax skip:(int)skip limit:(int)limit {
    int x = region.origin.x;
    int y = region.origin.y;

    int width = region.size.width;
    int height = region.size.height;

    unsigned char *buffer = renderImageRegionToBuffer(img, region, width, height);
    if (!buffer)
    {
        return nil;
    }

    long count = 0;
    int collected = 0;
    NSMutableString *points = [NSMutableString string];
    for (int currentY = 0; currentY < height; currentY += skip + 1)
    {
        for (int currentX = 0; currentX < width; currentX += skip + 1)
        {
            size_t baseAddress = ((size_t)currentY * (size_t)width + (size_t)currentX) * 4;

            unsigned char red = buffer[baseAddress];
            unsigned char green = buffer[baseAddress + 1];
            unsigned char blue = buffer[baseAddress + 2];

            if (red >= redMin && red <= redMax && green >= greenMin && green <= greenMax && blue >= blueMin && blue <= blueMax)
            {
                count++;
                if (limit > 0 && collected < limit)
                {
                    [points appendFormat:@";;%d;;%d", x + currentX, y + currentY];
                    collected++;
                }
            }
        }
    }

    free(buffer);
    return [NSString stringWithFormat:@"%ld%@", count, points];
}

@end