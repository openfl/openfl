package openfl.display._internal;

#if !flash
@:access(openfl.display.DisplayObject)
@:access(openfl.display.SimpleButton)
class DOMSimpleButton
{
	public static function renderDrawable(simpleButton:SimpleButton, renderer:DOMRenderer):Void
	{
		#if !neko
		if (simpleButton.__currentState != null)
		{
			renderer.__updateCacheBitmap(simpleButton, false);

			if (simpleButton.__cacheBitmap != null && !simpleButton.__isCacheBitmapRender)
			{
				DOMSimpleButton.renderDrawableClear(simpleButton, renderer);
				simpleButton.__previousStates.length = 0;
				simpleButton.__cacheBitmap.stage = simpleButton.stage;
				DOMBitmap.render(simpleButton.__cacheBitmap, renderer);
				renderer.__renderEvent(simpleButton);
				return;
			}
		}

		renderer.__pushMaskObject(simpleButton);

		for (previousState in simpleButton.__previousStates)
		{
			renderer.__renderDrawable(previousState);
		}

		simpleButton.__previousStates.length = 0;

		if (simpleButton.__currentState != null)
		{
			if (simpleButton.__currentState.stage != simpleButton.stage)
			{
				simpleButton.__currentState.__setStageReference(simpleButton.stage);
			}

			renderer.__renderDrawable(simpleButton.__currentState);
			if (renderer.__stage != null) simpleButton.__currentState.__renderDirty = false;
		}

		renderer.__popMaskObject(simpleButton);

		renderer.__renderEvent(simpleButton);
		#end
	}

	public static function renderDrawableClear(simpleButton:SimpleButton, renderer:DOMRenderer):Void
	{
		for (previousState in simpleButton.__previousStates)
		{
			renderer.__renderDrawableClear(previousState);
		}

		if (simpleButton.__currentState != null)
		{
			renderer.__renderDrawableClear(simpleButton.__currentState);
		}

		DOMDisplayObject.renderDrawableClear(simpleButton, renderer);
	}
}
#end
