package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.geom.ColorTransform;
import openfl.geom.Point;
import openfl.geom.Rectangle;
#if lime
import lime.graphics.Image;
#end

/**
	Copies of the parts of a BitmapData that tiles show, in the colors that their color
	transforms give, for the renderers that can't change colors while they draw.

	Tiles with the same part and the same color transform share a copy. The BitmapData keeps
	its copies until its pixels change, or until there are too many of them.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.geom.ColorTransform)
@SuppressWarnings("checkstyle:FieldDocComment")
class TileTints
{
	// The size of the copies of a BitmapData, in pixels. Up to twice as many are kept.
	private static inline var MAX_SIZE:Int = 4194304;
	// What a copy counts at least, so that there are not too many small ones either
	private static inline var MIN_COPY_SIZE:Int = 256;

	private static var tempColorTransform:ColorTransform = new ColorTransform();
	private static var tempPoint:Point = new Point();
	private static var tempRect:Rectangle = new Rectangle();

	private var copies:Map<Int, TileTint>;
	// Those that were not used since `copies` was full the last time
	private var oldCopies:Map<Int, TileTint>;
	#if lime
	private var image:Image;
	#end
	private var size:Int;
	private var version:Int;

	private function new()
	{
		copies = new Map();
		oldCopies = new Map();
		size = 0;
	}

	/**
		Sets `result` to the color transform of a tile in a container, as the hardware renderer combines them.
	**/
	public static function combine(result:ColorTransform, container:ColorTransform, tile:ColorTransform):Void
	{
		result.redMultiplier = container.redMultiplier * tile.redMultiplier;
		result.greenMultiplier = container.greenMultiplier * tile.greenMultiplier;
		result.blueMultiplier = container.blueMultiplier * tile.blueMultiplier;
		result.alphaMultiplier = container.alphaMultiplier * tile.alphaMultiplier;
		result.redOffset = container.redOffset + tile.redOffset;
		result.greenOffset = container.greenOffset + tile.greenOffset;
		result.blueOffset = container.blueOffset + tile.blueOffset;
		result.alphaOffset = container.alphaOffset + tile.alphaOffset;
	}

	/**
		The alpha to draw a tile with. It has the alpha multiplier of the color transform, so that no copy is needed for
		it. An alpha offset has to be added after the multiplier, so both are in the copy then.
	**/
	public static inline function getAlpha(colorTransform:ColorTransform, alpha:Float):Float
	{
		return colorTransform.alphaOffset == 0 ? alpha * colorTransform.alphaMultiplier : alpha;
	}

	/**
		The copy to draw a tile with, or `null` if the BitmapData has the right colors itself. `alpha` is what `getAlpha()`
		gives. If it is more than 1, that is in the copy too, and the tile is to be drawn with an alpha of 1.
	**/
	public static function get(bitmapData:BitmapData, rect:Rectangle, colorTransform:ColorTransform, alpha:Float):TileTint
	{
		#if lime
		// As in Flash, in steps of 1/256, so that not each small change needs another copy
		var redMultiplier = round(colorTransform.redMultiplier * 256);
		var greenMultiplier = round(colorTransform.greenMultiplier * 256);
		var blueMultiplier = round(colorTransform.blueMultiplier * 256);
		var redOffset = round(colorTransform.redOffset);
		var greenOffset = round(colorTransform.greenOffset);
		var blueOffset = round(colorTransform.blueOffset);
		var alphaOffset = round(colorTransform.alphaOffset);
		var alphaMultiplier = 256;

		if (colorTransform.alphaOffset != 0)
		{
			alphaMultiplier = round(colorTransform.alphaMultiplier * 256);
		}
		else if (alpha > 1)
		{
			alphaMultiplier = round(alpha * 256);
		}

		if (redMultiplier == 256 && greenMultiplier == 256 && blueMultiplier == 256 && alphaMultiplier == 256 && redOffset == 0 && greenOffset == 0
			&& blueOffset == 0 && alphaOffset == 0)
		{
			return null;
		}

		// One pixel more on each side, which smoothing may mix with those at the edges
		var x = Std.int(Math.max(Math.floor(rect.x) - 1, 0));
		var y = Std.int(Math.max(Math.floor(rect.y) - 1, 0));
		var width = Std.int(Math.min(Math.ceil(rect.right) + 1, bitmapData.width)) - x;
		var height = Std.int(Math.min(Math.ceil(rect.bottom) + 1, bitmapData.height)) - y;
		if (width <= 0 || height <= 0) return null;

		var tints = bitmapData.__tileTints;

		if (tints == null)
		{
			tints = bitmapData.__tileTints = new TileTints();
		}

		if (tints.image != bitmapData.image || tints.version != bitmapData.image.version)
		{
			tints.clear();
			tints.image = bitmapData.image;
			tints.version = bitmapData.image.version;
		}

		var hash = x;
		hash = (hash * 31) ^ y;
		hash = (hash * 31) ^ width;
		hash = (hash * 31) ^ height;
		hash = (hash * 31) ^ redMultiplier;
		hash = (hash * 31) ^ greenMultiplier;
		hash = (hash * 31) ^ blueMultiplier;
		hash = (hash * 31) ^ alphaMultiplier;
		hash = (hash * 31) ^ redOffset;
		hash = (hash * 31) ^ greenOffset;
		hash = (hash * 31) ^ blueOffset;
		hash = (hash * 31) ^ alphaOffset;

		var tint = tints.copies.get(hash);
		var isOld = false;

		if (tint == null)
		{
			tint = tints.oldCopies.get(hash);
			isOld = tint != null;
		}

		if (tint != null
			&& tint.x == x
			&& tint.y == y
			&& tint.width == width
			&& tint.height == height
			&& tint.redMultiplier == redMultiplier
			&& tint.greenMultiplier == greenMultiplier
			&& tint.blueMultiplier == blueMultiplier
			&& tint.alphaMultiplier == alphaMultiplier
			&& tint.redOffset == redOffset
			&& tint.greenOffset == greenOffset
			&& tint.blueOffset == blueOffset
			&& tint.alphaOffset == alphaOffset)
		{
			if (isOld)
			{
				tints.oldCopies.remove(hash);
				tints.add(hash, tint);
			}

			return tint;
		}

		// Another one with the same hash makes room for this one
		if (tint != null) tints.remove(hash, tint, isOld);

		tint = new TileTint();
		tint.x = x;
		tint.y = y;
		tint.width = width;
		tint.height = height;
		tint.redMultiplier = redMultiplier;
		tint.greenMultiplier = greenMultiplier;
		tint.blueMultiplier = blueMultiplier;
		tint.alphaMultiplier = alphaMultiplier;
		tint.redOffset = redOffset;
		tint.greenOffset = greenOffset;
		tint.blueOffset = blueOffset;
		tint.alphaOffset = alphaOffset;

		tempColorTransform.redMultiplier = redMultiplier / 256;
		tempColorTransform.greenMultiplier = greenMultiplier / 256;
		tempColorTransform.blueMultiplier = blueMultiplier / 256;
		tempColorTransform.alphaMultiplier = alphaMultiplier / 256;
		tempColorTransform.redOffset = redOffset;
		tempColorTransform.greenOffset = greenOffset;
		tempColorTransform.blueOffset = blueOffset;
		tempColorTransform.alphaOffset = alphaOffset;

		tempRect.setTo(x, y, width, height);
		tint.bitmapData = new BitmapData(width, height, true, 0);
		tint.bitmapData.copyPixels(bitmapData, tempRect, tempPoint);
		tint.bitmapData.colorTransform(tint.bitmapData.rect, tempColorTransform);

		tints.add(hash, tint);
		return tint;
		#else
		return null;
		#end
	}

	/**
		Frees all copies.
	**/
	public function clear():Void
	{
		disposeAll(copies);
		disposeAll(oldCopies);
		copies = new Map();
		oldCopies = new Map();
		size = 0;
	}

	private function add(hash:Int, tint:TileTint):Void
	{
		var tintSize = getSize(tint);

		if (size > 0 && size + tintSize > MAX_SIZE)
		{
			disposeAll(oldCopies);
			oldCopies = copies;
			copies = new Map();
			size = 0;
		}

		copies.set(hash, tint);
		size += tintSize;
	}

	private function remove(hash:Int, tint:TileTint, isOld:Bool):Void
	{
		if (isOld)
		{
			oldCopies.remove(hash);
		}
		else
		{
			copies.remove(hash);
			size -= getSize(tint);
		}

		tint.bitmapData.dispose();
	}

	private static function disposeAll(tints:Map<Int, TileTint>):Void
	{
		for (tint in tints)
		{
			tint.bitmapData.dispose();
		}
	}

	private static inline function getSize(tint:TileTint):Int
	{
		return Std.int(Math.max(tint.width * tint.height, MIN_COPY_SIZE));
	}

	// Nothing changes any more long before these limits, and they fit in an Int
	private static inline function round(value:Float):Int
	{
		return Math.round(Math.max(-0x20000, Math.min(0x20000, value)));
	}
}

/**
	A part of a BitmapData in other colors.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TileTint
{
	public var bitmapData:BitmapData;

	// The part, in pixels of the BitmapData
	public var x:Int;
	public var y:Int;
	public var width:Int;
	public var height:Int;

	// The multipliers in steps of 1/256
	public var redMultiplier:Int;
	public var greenMultiplier:Int;
	public var blueMultiplier:Int;
	public var alphaMultiplier:Int;
	public var redOffset:Int;
	public var greenOffset:Int;
	public var blueOffset:Int;
	public var alphaOffset:Int;

	public function new() {}
}
#end
