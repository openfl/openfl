package openfl.display._internal;

#if !flash
import openfl.display.DOMRenderer;
import openfl.media.Video;

@:access(openfl.media.Video)
@:access(openfl.net.NetStream)
@SuppressWarnings("checkstyle:FieldDocComment")
class DOMVideo
{
	public static function clear(video:Video, renderer:DOMRenderer):Void
	{
		#if (js && html5)
		DOMDisplayObject.clear(video, renderer);

		if (video.__active)
		{
			renderer.element.removeChild(video.__activeElement);
			video.__active = false;
			video.__activeElement = null;
		}
		#end
	}

	public static function render(video:Video, renderer:DOMRenderer):Void
	{
		#if (js && html5)
		var element:Dynamic = video.__getElement();

		if (video.stage != null && element != null && !video.__isCleared() && video.__worldVisible && video.__renderable)
		{
			if (video.__active && video.__activeElement != element)
			{
				clear(video, renderer);
			}

			if (!video.__active)
			{
				renderer.__initializeElement(video, element);
				video.__active = true;
				video.__activeElement = element;
				video.__dirty = true;
			}

			if (video.__dirty)
			{
				element.width = Std.int(video.__width);
				element.height = Std.int(video.__height);
				video.__dirty = false;
			}

			renderer.__updateClip(video);
			renderer.__applyStyle(video, true, true, true);
		}
		else
		{
			clear(video, renderer);
		}
		#end
	}

	public static function renderDrawable(video:Video, renderer:DOMRenderer):Void
	{
		DOMVideo.render(video, renderer);
		renderer.__renderEvent(video);
	}

	public static function renderDrawableClear(video:Video, renderer:DOMRenderer):Void
	{
		DOMDisplayObject.renderDrawableClear(video, renderer);
	}
}
#end
