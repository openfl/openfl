package openfl.display._internal;

#if !flash
#if !openfl_debug
@:fileXml(' tags="haxe,release" ')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DisplayObjectContainer)
@:access(openfl.display.Graphics)
class Context3DDisplayObjectContainer
{
	public static function renderDrawable(displayObjectContainer:DisplayObjectContainer, renderer:OpenGLRenderer):Void
	{
		displayObjectContainer.__cleanupRemovedChildren();

		if (!displayObjectContainer.__renderable || !displayObjectContainer.__hasWorldAlpha())
		{
			displayObjectContainer.__drawsNothing = false;
			return;
		}

		// Nothing to draw at the last render, and nothing changed at or below it since
		if (displayObjectContainer.__drawsNothing && !displayObjectContainer.__renderDirty) return;
		displayObjectContainer.__drawsNothing = false;

		Context3DDisplayObject.renderDrawable(displayObjectContainer, renderer);

		if (displayObjectContainer.__cacheBitmap != null && !displayObjectContainer.__isCacheBitmapRender) return;

		if (displayObjectContainer.__children.length > 0)
		{
			renderer.__pushMaskObject(displayObjectContainer);
			// renderer.filterManager.pushObject (this);

			if (renderer.__stage != null)
			{
				for (child in displayObjectContainer.__children)
				{
					renderer.__renderDrawable(child);
					child.__renderDirty = false;
				}

				displayObjectContainer.__renderDirty = false;
				displayObjectContainer.__drawsNothing = __isEmpty(displayObjectContainer);
			}
			else
			{
				for (child in displayObjectContainer.__children)
				{
					renderer.__renderDrawable(child);
				}
			}
		}

		if (displayObjectContainer.__children.length > 0)
		{
			// renderer.filterManager.popObject (this);
			renderer.__popMaskObject(displayObjectContainer);
		}
	}

	public static function renderDrawableMask(displayObjectContainer:DisplayObjectContainer, renderer:OpenGLRenderer):Void
	{
		displayObjectContainer.__cleanupRemovedChildren();

		if (displayObjectContainer.__graphics != null)
		{
			// Context3DGraphics.renderMask (displayObjectContainer.__graphics, renderer);
			Context3DShape.renderMask(displayObjectContainer, renderer);
		}

		for (child in displayObjectContainer.__children)
		{
			renderer.__renderDrawableMask(child);
		}
	}

	/**
		Whether there is nothing to draw in a container that was just rendered, at any depth. Only containers are looked
		into: any other child counts as something, even when it is not visible. An opaque background does not, as a
		container without anything in it has no size.
	**/
	private static function __isEmpty(container:DisplayObjectContainer):Bool
	{
		if (container.__drawableType != SPRITE
			// on HTML5, clear() leaves a command behind
			|| (container.__graphics != null && container.__graphics.__visible && container.__graphics.__commands.length > 0)
			|| container.__filters != null
			|| container.__cacheAsBitmap
			|| container.__cacheBitmap != null
			|| container.__customRenderEvent != null) return false;

		for (child in container.__children)
		{
			if (child.__drawsNothing) continue;
			if (child.__drawableType != SPRITE) return false;

			var childContainer:DisplayObjectContainer = cast child;
			if (childContainer.__children.length > 0 || !__isEmpty(childContainer)) return false;
		}

		return true;
	}
}
#end
