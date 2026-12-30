package openfl.display._internal;

#if !flash
#if !openfl_debug
@:fileXml(' tags="haxe,release" ')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.SimpleButton)
class Context3DSimpleButton
{
	public static function renderDrawable(simpleButton:SimpleButton, renderer:OpenGLRenderer):Void
	{
		if (!simpleButton.__renderable || !simpleButton.__hasWorldAlpha() || simpleButton.__currentState == null) return;

		renderer.__updateCacheBitmap(simpleButton, false);

		if (simpleButton.__cacheBitmap != null && !simpleButton.__isCacheBitmapRender)
		{
			Context3DBitmap.render(simpleButton.__cacheBitmap, renderer);
			renderer.__renderEvent(simpleButton);
			return;
		}

		renderer.__pushMaskObject(simpleButton);
		renderer.__renderDrawable(simpleButton.__currentState);
		// So that the next change of the state is passed on to the button, whose cache bitmap shows it
		if (renderer.__stage != null) simpleButton.__currentState.__renderDirty = false;
		renderer.__popMaskObject(simpleButton);

		renderer.__renderEvent(simpleButton);
	}

	public static function renderDrawableMask(simpleButton:SimpleButton, renderer:OpenGLRenderer):Void
	{
		if (simpleButton.__currentState == null) return;

		renderer.__renderDrawableMask(simpleButton.__currentState);
	}
}
#end
