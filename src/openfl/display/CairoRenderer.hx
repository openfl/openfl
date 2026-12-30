package openfl.display;

#if !flash
import openfl.display._internal.CacheBitmapMask;
import openfl.display._internal.CairoBitmap;
import openfl.display._internal.CairoBitmapData;
import openfl.display._internal.CairoDisplayObject;
import openfl.display._internal.CairoDisplayObjectContainer;
import openfl.display._internal.CairoGraphics;
import openfl.display._internal.CairoShape;
import openfl.display._internal.CairoSimpleButton;
import openfl.display._internal.CairoTextField;
import openfl.display._internal.CairoTilemap;
import openfl.display._internal.CairoVideo;
import openfl.display._internal.Plane3D;
import openfl.display._internal.SoftwareBlendMode;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoExtend;
import lime.graphics.cairo.CairoFilter;
import lime.graphics.cairo.CairoOperator;
import lime.graphics.cairo.CairoPattern;
import lime.graphics.cairo.CairoSurface;
import lime.graphics.CairoRenderContext;
import lime.math.Matrix3;
#end

/**
	**BETA**

	The CairoRenderer API exposes support for native Cairo render instructions within the
	`RenderEvent.RENDER_CAIRO` event
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Graphics)
@:access(openfl.display.IBitmapDrawable)
@:access(openfl.display.Stage)
@:access(openfl.display.Stage3D)
@:access(openfl.geom.Matrix)
@:allow(openfl.display._internal)
@:allow(openfl.display)
class CairoRenderer extends DisplayObjectRenderer
{
	/**
		The current Cairo render context
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public var cairo:#if lime CairoRenderContext #else Dynamic #end;

	@:noCompletion private var __matrix:Matrix;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __matrix3:#if lime Matrix3 #else Dynamic #end;

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function new(cairo:#if lime Cairo #else Dynamic #end)
	{
		super();

		#if lime_cairo
		this.cairo = cairo;

		__matrix = new Matrix();
		__matrix3 = new Matrix3();

		__type = CAIRO;
		#end
	}

	/**
		Set the matrix value for the current render context, or (optionally) another Cairo
		object
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function applyMatrix(transform:Matrix, cairo:#if lime Cairo #else Dynamic #end = null):Void
	{
		__applyMatrix(transform, cairo, NEVER);
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __applyMatrix(transform:Matrix, cairo:#if lime Cairo #else Dynamic #end, pixelSnapping:PixelSnapping):Void
	{
		if (cairo == null) cairo = this.cairo;

		__matrix.copyFrom(transform);

		if (this.cairo == cairo && __worldTransform != null)
		{
			__matrix.concat(__worldTransform);
		}

		__snapToPixels(__matrix, pixelSnapping);

		__matrix3.a = __matrix.a;
		__matrix3.b = __matrix.b;
		__matrix3.c = __matrix.c;
		__matrix3.d = __matrix.d;

		if (__roundPixels)
		{
			__matrix3.tx = Math.round(__matrix.tx);
			__matrix3.ty = Math.round(__matrix.ty);
		}
		else
		{
			__matrix3.tx = __matrix.tx;
			__matrix3.ty = __matrix.ty;
		}

		cairo.matrix = __matrix3;
	}

	@:noCompletion private override function __clear():Void
	{
		if (cairo == null) return;

		cairo.identityMatrix();

		if (__stage != null && __stage.__clearBeforeRender)
		{
			var cacheBlendMode = __blendMode;
			__setBlendMode(NORMAL);

			cairo.setSourceRGB(__stage.__colorSplit[0], __stage.__colorSplit[1], __stage.__colorSplit[2]);
			cairo.paint();

			__setBlendMode(cacheBlendMode);
		}
	}

	@:noCompletion private override function __popMask():Void
	{
		cairo.restore();
	}

	@:noCompletion private override function __popMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void
	{
		if (CacheBitmapMask.isClip(object))
		{
			__popMask();
		}

		if (handleScrollRect && object.__hasClippingScrollRect())
		{
			__popMaskRect();
		}
	}

	@:noCompletion private override function __popMaskRect():Void
	{
		cairo.restore();
	}

	@:noCompletion private override function __pushMask(mask:DisplayObject):Void
	{
		cairo.save();

		__clipToMask(mask);
	}

	@:noCompletion private function __clipToMask(mask:DisplayObject):Void
	{
		// A clipping layer in the range of another one is clipped by it as well
		if (mask.__hasClippingLayer && mask.__mask != null) __clipToMask(mask.__mask);

		applyMatrix(mask.__renderTransform, cairo);

		cairo.newPath();
		__renderDrawableMask(mask);
		cairo.clip();
	}

	@:noCompletion private override function __pushMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void
	{
		if (handleScrollRect && object.__hasClippingScrollRect())
		{
			if (object.__renderTransform3D != null)
			{
				// A 2D object inside a 3D one clips in its plane, as AIR 32 draws it
				cairo.save();
				__rectPath3D(object, object.__scrollRect);
				var fillRule = cairo.fillRule;
				cairo.fillRule = WINDING;
				cairo.clip();
				cairo.fillRule = fillRule;
			}
			else
			{
				__pushMaskRect(object.__scrollRect, object.__renderTransform);
			}
		}

		if (CacheBitmapMask.isClip(object))
		{
			__pushMask(object.__mask);
			if (__stage != null) __setMaskClean(object.__mask);
		}
	}

	@:noCompletion private override function __pushMaskRect(rect:Rectangle, transform:Matrix):Void
	{
		cairo.save();

		applyMatrix(transform, cairo);

		cairo.newPath();
		cairo.rectangle(rect.x, rect.y, rect.width, rect.height);
		cairo.clip();
	}

	// Fills the rectangle `rect` of `object`'s space, which is drawn in 3D, with `color`, in perspective
	@:noCompletion private function __fillRect3D(object:DisplayObject, rect:Rectangle, color:Int):Void
	{
		#if lime_cairo
		cairo.save();
		__rectPath3D(object, rect);
		cairo.setSourceRGB(((color >> 16) & 0xFF) / 0xFF, ((color >> 8) & 0xFF) / 0xFF, (color & 0xFF) / 0xFF);
		cairo.fill();
		cairo.restore();
		#end
	}

	// The path of the rectangle `rect` of `object`'s space, which is drawn in 3D, where it is drawn: the
	// triangles of its part in front of the near plane, as one path, so that their shared edges leave no
	// seam. The matrix is left as the identity.
	@:noCompletion private function __rectPath3D(object:DisplayObject, rect:Rectangle):Void
	{
		#if lime_cairo
		var transform = Matrix.__pool.get();
		transform.translate(rect.x, rect.y);
		var count = Plane3D.build(object, transform, __worldTransform, rect.width, rect.height);
		Matrix.__pool.release(transform);

		cairo.identityMatrix();
		cairo.newPath();

		var triangles = Plane3D.triangles;

		for (i in 0...count)
		{
			var j = i * 12;
			cairo.moveTo(triangles[j + 2], triangles[j + 3]);
			cairo.lineTo(triangles[j + 6], triangles[j + 7]);
			cairo.lineTo(triangles[j + 10], triangles[j + 11]);
			cairo.closePath();
		}
		#end
	}

	@:noCompletion private override function __render(object:IBitmapDrawable):Void
	{
		if (cairo == null) return;

		__renderDrawable(object);
	}

	@:noCompletion private function __renderDrawable(object:IBitmapDrawable):Void
	{
		if (object == null) return;

		__renderWithBlendMode(object);
	}

	@:noCompletion private override function __renderBlended(displayObject:DisplayObject):Bool
	{
		return SoftwareBlendMode.render(displayObject, this);
	}

	@:noCompletion private override function __renderDrawableObject(object:IBitmapDrawable):Void
	{
		switch (object.__drawableType)
		{
			case BITMAP_DATA:
				CairoBitmapData.renderDrawable(cast object, this);
			case STAGE, SPRITE:
				CairoDisplayObjectContainer.renderDrawable(cast object, this);
			case BITMAP:
				CairoBitmap.renderDrawable(cast object, this);
			case SHAPE:
				CairoDisplayObject.renderDrawable(cast object, this);
			case SIMPLE_BUTTON:
				CairoSimpleButton.renderDrawable(cast object, this);
			case TEXT_FIELD:
				CairoTextField.renderDrawable(cast object, this);
			case VIDEO:
				CairoVideo.renderDrawable(cast object, this);
			case TILEMAP:
				CairoTilemap.renderDrawable(cast object, this);
			default:
		}
	}

	// Draws `surface`, a `width` x `height` image whose pixels `transform` takes to the space of `object`,
	// which is drawn in 3D, as a plane in perspective, as Flash draws a 3D object: in triangles, each with
	// the affine map of its corners (Plane3D)
	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __renderSurface3D(object:DisplayObject, surface:#if lime CairoSurface #else Dynamic #end, width:Float, height:Float,
			transform:Matrix, alpha:Float, smooth:Bool):Void
	{
		#if lime_cairo
		var count = Plane3D.build(object, transform, __worldTransform, width, height);
		if (count == 0) return;

		var bounds = Plane3D.bounds;
		var triangles = Plane3D.triangles;

		cairo.save();
		cairo.identityMatrix();

		// The group the triangles are added up in is only as large as what they cover
		cairo.newPath();
		cairo.rectangle(Math.floor(bounds[0]) - 1, Math.floor(bounds[1]) - 1, Math.ceil(bounds[2] - bounds[0]) + 3, Math.ceil(bounds[3] - bounds[1]) + 3);
		cairo.clip();

		// Each triangle is filled on its own; added up in a group, the coverage of their shared edges adds
		// to one, so they leave no seam, and the group is then drawn as one image
		cairo.pushGroup();
		cairo.setOperator(ADD);

		var pattern = CairoPattern.createForSurface(surface);
		pattern.filter = smooth ? CairoFilter.GOOD : CairoFilter.NEAREST;
		// The edges are those of the triangles, not a fade into what is outside the image
		pattern.extend = CairoExtend.PAD;

		for (i in 0...count)
		{
			var j = i * 12;
			var u0 = triangles[j], v0 = triangles[j + 1], x0 = triangles[j + 2], y0 = triangles[j + 3];
			var du1 = triangles[j + 4] - u0, dv1 = triangles[j + 5] - v0;
			var dx1 = triangles[j + 6] - x0, dy1 = triangles[j + 7] - y0;
			var du2 = triangles[j + 8] - u0, dv2 = triangles[j + 9] - v0;
			var dx2 = triangles[j + 10] - x0, dy2 = triangles[j + 11] - y0;

			// Too thin to cover anything, and a matrix Cairo could not invert, which would stop it drawing
			var area = dx1 * dy2 - dx2 * dy1;
			if (Math.abs(area) < 1e-9) continue;

			// The affine map of the triangle's corners from the target back to the image. The path is in
			// the target's space, so the triangles share their corners exactly and leave no gap.
			var a = (du1 * dy2 - du2 * dy1) / area;
			var b = (dv1 * dy2 - dv2 * dy1) / area;
			var c = (du2 * dx1 - du1 * dx2) / area;
			var d = (dv2 * dx1 - dv1 * dx2) / area;
			__matrix3.a = a;
			__matrix3.b = b;
			__matrix3.c = c;
			__matrix3.d = d;
			__matrix3.tx = u0 - a * x0 - c * y0;
			__matrix3.ty = v0 - b * x0 - d * y0;
			pattern.matrix = __matrix3;
			cairo.source = pattern;

			cairo.newPath();
			cairo.moveTo(x0, y0);
			cairo.lineTo(triangles[j + 6], triangles[j + 7]);
			cairo.lineTo(triangles[j + 10], triangles[j + 11]);
			cairo.closePath();
			cairo.fill();
		}

		cairo.popGroupToSource();

		if (alpha >= 1)
		{
			cairo.paint();
		}
		else
		{
			cairo.paintWithAlpha(alpha);
		}

		cairo.restore();
		#end
	}

	@:noCompletion private function __renderDrawableMask(object:IBitmapDrawable):Void
	{
		if (object == null) return;

		switch (object.__drawableType)
		{
			case BITMAP_DATA:
				CairoBitmapData.renderDrawableMask(cast object, this);
			case STAGE, SPRITE:
				CairoDisplayObjectContainer.renderDrawableMask(cast object, this);
			case BITMAP:
				CairoBitmap.renderDrawableMask(cast object, this);
			case SHAPE:
				CairoShape.renderDrawableMask(cast object, this);
			case SIMPLE_BUTTON:
				CairoSimpleButton.renderDrawableMask(cast object, this);
			case TEXT_FIELD:
				CairoTextField.renderDrawableMask(cast object, this);
			case VIDEO:
				CairoVideo.renderDrawableMask(cast object, this);
			case TILEMAP:
				CairoTilemap.renderDrawableMask(cast object, this);
			default:
		}
	}

	@:noCompletion private override function __setBlendMode(value:BlendMode):Void
	{
		if (value == null || value == NORMAL) value = __containerBlendMode;
		if (value == null) value = NORMAL;
		if (__blendMode == value) return;

		__blendMode = value;
		__setBlendModeCairo(cairo, value);

		#if lime
		// A tile, as objects are left out before
		if (value == ERASE && __isOpaque()) cairo.setOperator(CairoOperator.DEST);
		#end
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __setBlendModeCairo(cairo:#if lime Cairo #else Dynamic #end, value:BlendMode):Void
	{
		#if lime
		switch (value)
		{
			case ADD:
				cairo.setOperator(CairoOperator.ADD);

			case DARKEN:
				cairo.setOperator(CairoOperator.DARKEN);

			case DIFFERENCE:
				cairo.setOperator(CairoOperator.DIFFERENCE);

			case ERASE:
				cairo.setOperator(CairoOperator.DEST_OUT);

			case HARDLIGHT:
				cairo.setOperator(CairoOperator.HARD_LIGHT);

			case LAYER:
				cairo.setOperator(CairoOperator.OVER);

			case LIGHTEN:
				cairo.setOperator(CairoOperator.LIGHTEN);

			case MULTIPLY:
				cairo.setOperator(CairoOperator.MULTIPLY);

			case OVERLAY:
				cairo.setOperator(CairoOperator.OVERLAY);

			case SCREEN:
				cairo.setOperator(CairoOperator.SCREEN);

			// Objects with ALPHA, INVERT or SUBTRACT are drawn by SoftwareBlendMode
			default:
				cairo.setOperator(CairoOperator.OVER);
		}
		#end
	}
}
#else
typedef CairoRenderer = Dynamic;
#end
