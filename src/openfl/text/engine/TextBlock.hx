package openfl.text.engine;

#if !flash
// only what ContentElement needs so far. __contentChanged() gets the index from which on the
// content has changed, or -1 if no line becomes invalid
@:access(openfl.text.engine.ContentElement)
@:final class TextBlock
{
	public var content(get, set):ContentElement;

	@:noCompletion private var __content:ContentElement;
	@:noCompletion private var __changes:Array<Int> = [];

	public function new(content:ContentElement = null)
	{
		this.content = content;
	}

	@:noCompletion private function __contentChanged(beginIndex:Int):Void
	{
		__changes.push(beginIndex);
	}

	@:noCompletion private function get_content():ContentElement
	{
		return __content;
	}

	@:noCompletion private function set_content(value:ContentElement):ContentElement
	{
		if (__content != null) __content.__block = null;
		__content = value;
		if (value != null) value.__block = this;
		return value;
	}
}
#else
typedef TextBlock = flash.text.engine.TextBlock;
#end
