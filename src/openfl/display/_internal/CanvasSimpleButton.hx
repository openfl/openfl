package openfl.display._internal;

#if !flash
@:access(openfl.display.DisplayObject)
@:access(openfl.display.SimpleButton)
class CanvasSimpleButton
{
	public static function renderDrawable(simpleButton:SimpleButton, renderer:CanvasRenderer):Void
	{
		if (!simpleButton.__renderable || !simpleButton.__hasWorldAlpha() || simpleButton.__currentState == null) return;

		#if !neko
		renderer.__updateCacheBitmap(simpleButton, false);

		if (simpleButton.__cacheBitmap != null && !simpleButton.__isCacheBitmapRender)
		{
			CanvasBitmap.render(simpleButton.__cacheBitmap, renderer);
			renderer.__renderEvent(simpleButton);
			return;
		}

		renderer.__pushMaskObject(simpleButton);
		renderer.__renderDrawable(simpleButton.__currentState);
		// So that the next change of the state is passed on to the button, whose cache bitmap shows it
		if (renderer.__stage != null) simpleButton.__currentState.__renderDirty = false;
		renderer.__popMaskObject(simpleButton);

		renderer.__renderEvent(simpleButton);
		#end
	}

	public static function renderDrawableMask(simpleButton:SimpleButton, renderer:CanvasRenderer):Void
	{
		// var bounds = Rectangle.__pool.get ();
		// simpleButton.__getLocalBounds (bounds);

		// renderer.context.rect (bounds.x, bounds.y, bounds.width, bounds.height);

		// Rectangle.__pool.release (bounds);
		if (simpleButton.__currentState != null)
		{
			renderer.setTransform(simpleButton.__currentState.__renderTransform, renderer.context);
			renderer.__renderDrawableMask(simpleButton.__currentState);
		}
	}
}
#end
