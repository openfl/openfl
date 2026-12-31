package;

import openfl.external.ExternalInterface;
import utest.Assert;
import utest.Test;

class ExternalInterfaceTest extends Test
{
	public function test_available()
	{
		// TODO: Confirm functionality

		var exists = ExternalInterface.available;

		Assert.notNull(exists);
	}

	public function test_marshallExceptions()
	{
		// TODO: Confirm functionality

		var exists = ExternalInterface.marshallExceptions;

		Assert.notNull(exists);
	}

	// public function test_objectID()
	// {
	// 	// TODO: Confirm functionality
	// 	var exists = ExternalInterface.objectID;
	// 	// Might be defined if running IE
	// 	// Assert.isNull (exists);
	// }

	public function test_addCallback()
	{
		// TODO: Confirm functionality

		var exists = ExternalInterface.addCallback;

		Assert.notNull(exists);
	}

	public function test_call()
	{
		// TODO: Confirm functionality

		var exists = ExternalInterface.call;

		Assert.notNull(exists);
	}

	#if (js && html5)
	public function test_call_arguments()
	{
		var list = "(function() { return arguments.length + ' ' + Array.prototype.map.call(arguments, String).join(','); })";
		Assert.equals("0 ", ExternalInterface.call(list));
		Assert.equals("1 a", ExternalInterface.call(list, "a"));
		Assert.equals("2 null,5", ExternalInterface.call(list, null, 5));
		Assert.equals("3 a,null,c", ExternalInterface.call(list, "a", null, "c"));
		Assert.equals("5 null,null,null,null,1", ExternalInterface.call(list, null, null, null, null, 1));
		Assert.equals("5 1,2,3,4,5", ExternalInterface.call(list, 1, 2, 3, 4, 5));
		Assert.equals("3 0,false,", ExternalInterface.call(list, 0, false, ""));
		// Those at the end that are null are not there
		Assert.equals("1 a", ExternalInterface.call(list, "a", null, null));
	}

	public function test_call_functionText()
	{
		for (text in [
			"(function() { return document.nodeName; })",
			"function() { return document.nodeName; }",
			"function(){return document.nodeName}",
			"function named(a) { return document.nodeName; } // with a comment",
			"(function() {\n return document.nodeName;\n})",
			"\n\tfunction() {\n return document.nodeName;\n}\n"
		])
		{
			Assert.equals("#document", ExternalInterface.call(text), text);
		}
		Assert.equals(7, ExternalInterface.call("function(a, b) { return Math.max(a, b); }", 3, 7));
		Assert.isNull(ExternalInterface.call("function( { return document.nodeName; }"));
	}

	public function test_call_statements()
	{
		// A text in brackets is taken as it is. The two brackets need not belong together.
		var log:Array<String> = js.Lib.eval("window.logOfTest = []");
		ExternalInterface.call("(function(){logOfTest.push('one')})();(function(){logOfTest.push('two')})()");
		Assert.equals("one two", log.join(" "));
		Assert.equals("three 3", ExternalInterface.call("(function(){logOfTest.push('three')}(), function(a){return logOfTest[2] + ' ' + a})", 3));
		Assert.equals("four", ExternalInterface.call("(logOfTest.push('four'));(function(){return logOfTest[3]})"));
		Assert.equals(4, log.length);

		// One that begins with a function can go on behind it
		Assert.equals("five 5", ExternalInterface.call("function five(a){return 'five ' + a} five", 5));
	}

	public function test_call_name()
	{
		js.Lib.eval("window.functionsOfTest = {name: 'outer', getName: function() { return this.name; }, inner: {name: 'inner', getName: function() { return this.name; }}};");
		js.Lib.eval("window.functionOfTest = function(a) { return 'one ' + a; };");
		Assert.equals("outer", ExternalInterface.call("functionsOfTest.getName"));
		Assert.equals("inner", ExternalInterface.call("functionsOfTest.inner.getName"));
		Assert.equals("one 1", ExternalInterface.call("functionOfTest", 1));
		Assert.isNull(ExternalInterface.call("functionsOfTest.name"));
		Assert.isNull(ExternalInterface.call("functionsOfTest.missing"));
		Assert.isNull(ExternalInterface.call("noFunctionOfTest"));

		// Names that call() could have for something of its own
		for (name in ["text", "parameters", "functionText", "functions"])
		{
			js.Lib.eval('window.${name} = {getName: function() { return "${name}"; }};');
			Assert.equals(name, ExternalInterface.call('${name}.getName'));
			js.Lib.eval('window.${name} = function() { return "${name}()"; };');
			Assert.equals('${name}()', ExternalInterface.call(name));
			js.Lib.eval('delete window.${name}');
		}
	}
	#end
}
