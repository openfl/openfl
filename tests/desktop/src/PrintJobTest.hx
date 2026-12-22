package;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.geom.Rectangle;
import openfl.printing.PaperSize;
import openfl.printing.PrintJob;
import openfl.printing.PrintJobOptions;
import openfl.printing.PrintJobOrientation;
import openfl.printing.PrintMethod;
import openfl.printing.PrintUIOptions;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.errors.IllegalOperationError;
#end
#if (js && html5)
import js.Browser;
#end

/**
	The values are what AIR 32 gives on Windows, but for those that a printer decides. No test starts a print job in AIR.
**/
#if !flash
@:access(openfl.printing.PrintJob)
#end
class PrintJobTest extends Test
{
	private function checkError(run:Void->Void, errorID:Int, message:String, ?pos:haxe.PosInfos):Void
	{
		try
		{
			run();
			Assert.fail("no error", pos);
		}
		catch (e:Error)
		{
			Assert.equals(errorID, e.errorID, null, pos);
			Assert.equals(message, e.message, null, pos);
		}
	}

	public function test_defaults():Void
	{
		var job = new PrintJob();
		Assert.isFalse(PrintJob.active);
		Assert.isFalse(PrintJob.printers.fixed);
		Assert.notEquals(PrintJob.printers, PrintJob.printers);
		Assert.equals("portrait", Std.string(job.orientation));
		Assert.equals("Flash", job.jobName);
		Assert.equals(1, job.copies);
		Assert.equals(0, job.firstPage);
		Assert.equals(0, job.lastPage);
		Assert.isTrue(job.isColor);

		#if !flash
		// AIR gives those of the printer
		Assert.isFalse(PrintJob.supportsPageSetupDialog);
		Assert.equals(0, PrintJob.printers.length);
		Assert.isNull(job.printer);
		Assert.equals(600.0, job.maxPixelsPerInch);
		Assert.isTrue(job.paperArea.equals(new Rectangle()));
		Assert.isTrue(job.printableArea.equals(new Rectangle()));
		Assert.equals(0, job.paperWidth);
		Assert.equals(0, job.paperHeight);
		Assert.equals(0, job.pageWidth);
		Assert.equals(0, job.pageHeight);
		#end
	}

	public function test_jobName():Void
	{
		var job = new PrintJob();
		job.jobName = "job";
		Assert.equals("job", job.jobName);
		job.jobName = null;
		Assert.equals("job", job.jobName);
		job.jobName = "";
		Assert.equals("", job.jobName);
	}

	public function test_copies():Void
	{
		var job = new PrintJob();
		for (copies in [3, 0, -1])
		{
			job.copies = copies;
			Assert.equals(copies, job.copies);
		}
	}

	public function test_printer():Void
	{
		// Any but one of PrintJob.printers is ignored
		var job = new PrintJob();
		var printer = job.printer;
		job.printer = "openfl: no such printer";
		Assert.equals(printer, job.printer);
		job.printer = null;
		Assert.equals(printer, job.printer);
	}

	#if !flash
	public function test_orientation():Void
	{
		// Lime's extern for AIR has the property read only
		var job = new PrintJob();
		job.orientation = PrintJobOrientation.LANDSCAPE;
		Assert.equals(PrintJobOrientation.LANDSCAPE, job.orientation);
		job.orientation = PrintJobOrientation.PORTRAIT;
		Assert.equals(PrintJobOrientation.PORTRAIT, job.orientation);
		job.orientation = PrintJobOrientation.LANDSCAPE;
		checkError(function() job.orientation = null, 2008, "Error #2008: Parameter PrintJobOrientation must be one of the accepted values.");
		Assert.equals(PrintJobOrientation.LANDSCAPE, job.orientation);
	}

	public function test_selectPaperSize():Void
	{
		// In points, 72 to the inch. AIR gives 595 by 842 for A4 and 612 by 792 for Letter, and the fractions of the printer
		var sizes:Array<{size:PaperSize, width:Float, height:Float}> = [
			{size: PaperSize.A4, width: 595.28, height: 841.89},
			{size: PaperSize.A5, width: 419.53, height: 595.28},
			{size: PaperSize.A6, width: 297.64, height: 419.53},
			{size: PaperSize.CHOUKEI3GOU, width: 340.16, height: 666.14},
			{size: PaperSize.CHOUKEI4GOU, width: 255.12, height: 581.10},
			{size: PaperSize.ENV_10, width: 297, height: 684},
			{size: PaperSize.ENV_B5, width: 498.90, height: 708.66},
			{size: PaperSize.ENV_C5, width: 459.21, height: 649.13},
			{size: PaperSize.ENV_DL, width: 311.81, height: 623.62},
			{size: PaperSize.ENV_MONARCH, width: 279, height: 540},
			{size: PaperSize.ENV_PERSONAL, width: 261, height: 468},
			{size: PaperSize.EXECUTIVE, width: 522, height: 756},
			{size: PaperSize.FOLIO, width: 612, height: 936},
			{size: PaperSize.JIS_B5, width: 515.91, height: 728.50},
			{size: PaperSize.LEGAL, width: 612, height: 1008},
			{size: PaperSize.LETTER, width: 612, height: 792},
			{size: PaperSize.STATEMENT, width: 396, height: 612}
		];
		var job = new PrintJob();

		for (paper in sizes)
		{
			job.selectPaperSize(paper.size);
			Assert.floatEquals(paper.width, job.paperArea.width, 0.006, Std.string(paper.size));
			Assert.floatEquals(paper.height, job.paperArea.height, 0.006, Std.string(paper.size));
			Assert.equals(0.0, job.paperArea.x);
			Assert.equals(0.0, job.paperArea.y);
			Assert.isTrue(job.printableArea.equals(job.paperArea));
			Assert.equals(Math.round(paper.width), job.paperWidth);
			Assert.equals(Math.round(paper.height), job.paperHeight);
			Assert.equals(job.paperWidth, job.pageWidth);
			Assert.equals(job.paperHeight, job.pageHeight);
		}
	}
	#end

	public function test_selectPaperSizeOfNone():Void
	{
		var job = new PrintJob();
		checkError(function() job.selectPaperSize(null), 2008, "Error #2008: Parameter PaperSize must be one of the accepted values.");
	}

	public function test_areasAreCopies():Void
	{
		var job = new PrintJob();
		var width = job.paperArea.width;
		job.paperArea.width = width + 5;
		Assert.equals(width, job.paperArea.width);
		width = job.printableArea.width;
		job.printableArea.width = width + 5;
		Assert.equals(width, job.printableArea.width);
	}

	public function test_withoutStart():Void
	{
		var job = new PrintJob();
		checkError(function() job.addPage(new Sprite()), 2057, "Error #2057: The page could not be added to the print job.");
		checkError(function() job.addPage(null), 2057, "Error #2057: The page could not be added to the print job.");
		job.send();
		job.terminate();
		Assert.isFalse(PrintJob.active);
	}

	public function test_options():Void
	{
		var options = new PrintJobOptions();
		Assert.isFalse(options.printAsBitmap);
		Assert.isNull(options.printMethod);
		Assert.isTrue(Math.isNaN(options.pixelsPerInch));
		options.pixelsPerInch = -5;
		Assert.equals(-5.0, options.pixelsPerInch);

		options = new PrintJobOptions(true);
		Assert.isTrue(options.printAsBitmap);
		Assert.isNull(options.printMethod);
		for (method in [PrintMethod.VECTOR, PrintMethod.AUTO, PrintMethod.BITMAP])
		{
			options.printMethod = method;
			Assert.equals(method, options.printMethod);
		}
		// Each keeps to itself
		options.printAsBitmap = false;
		Assert.equals(PrintMethod.BITMAP, options.printMethod);
		checkError(function() options.printMethod = null, 2008, "Error #2008: Parameter printMethod must be one of the accepted values.");
		// AIR 32 has set it all the same
		Assert.isNull(options.printMethod);
	}

	public function test_uiOptions():Void
	{
		var options = new PrintUIOptions();
		Assert.isFalse(options.disablePageRange);
		Assert.isTrue(options.minPage == 0);
		Assert.isTrue(options.maxPage == 0);
		options.minPage = 5;
		options.maxPage = 2;
		Assert.isTrue(options.minPage == 5);
		Assert.isTrue(options.maxPage == 2);
	}

	public function test_constants():Void
	{
		Assert.same(["auto", "bitmap", "vector"], [Std.string(PrintMethod.AUTO), Std.string(PrintMethod.BITMAP), Std.string(PrintMethod.VECTOR)]);
		Assert.same([
			"a4", "a5", "a6", "choukei3gou", "choukei4gou", "env_10", "env_b5", "env_c5", "env_dl", "env_monarch", "env_personal", "executive", "folio",
			"jis_b5", "legal", "letter", "statement"
		], [
			for (size in [
				PaperSize.A4, PaperSize.A5, PaperSize.A6, PaperSize.CHOUKEI3GOU, PaperSize.CHOUKEI4GOU, PaperSize.ENV_10, PaperSize.ENV_B5,
				PaperSize.ENV_C5, PaperSize.ENV_DL, PaperSize.ENV_MONARCH, PaperSize.ENV_PERSONAL, PaperSize.EXECUTIVE, PaperSize.FOLIO,
				PaperSize.JIS_B5, PaperSize.LEGAL, PaperSize.LETTER, PaperSize.STATEMENT
			]) Std.string(size)
		]);
	}

	#if !flash
	public function test_showPageSetupDialog():Void
	{
		try
		{
			new PrintJob().showPageSetupDialog();
			Assert.fail("no error");
		}
		catch (e:IllegalOperationError)
		{
			Assert.equals(2014, e.errorID);
		}
	}

	public function test_active():Void
	{
		// In AIR a job is active from start2() to terminate(), and terminate() can be called again
		var job = new PrintJob();
		Assert.equals(PrintJob.isSupported, job.start2(null, false));
		Assert.equals(PrintJob.isSupported, PrintJob.active);
		job.terminate();
		Assert.isFalse(PrintJob.active);
		job.terminate();
		Assert.isFalse(PrintJob.active);
		checkError(function() job.addPage(new Sprite()), 2057, "Error #2057: The page could not be added to the print job.");

		var second = new PrintJob();
		job.start();
		Assert.equals(PrintJob.isSupported, second.start());
		// The first job is over, and ending it again leaves the second alone
		job.terminate();
		Assert.equals(PrintJob.isSupported, PrintJob.active);
		second.terminate();
		Assert.isFalse(PrintJob.active);
	}

	public function test_pageRule():Void
	{
		var job = new PrintJob();
		// Nothing chosen: the browser's own setting holds
		Assert.isNull(job.__getPageRule());
		job.orientation = PrintJobOrientation.PORTRAIT;
		Assert.equals("@page { size: portrait; }", job.__getPageRule());
		job.orientation = PrintJobOrientation.LANDSCAPE;
		Assert.equals("@page { size: landscape; }", job.__getPageRule());
		job.selectPaperSize(PaperSize.LETTER);
		Assert.equals("@page { size: 792pt 612pt; }", job.__getPageRule());
		job.orientation = PrintJobOrientation.PORTRAIT;
		Assert.equals("@page { size: 612pt 792pt; }", job.__getPageRule());
	}
	#end

	#if (js && html5)
	private function createPage(color:Int):Sprite
	{
		var page = new Sprite();
		var shape = new Shape();
		shape.graphics.beginFill(color);
		shape.graphics.drawRect(-10, -20, 30, 40);
		page.addChild(shape);
		return page;
	}

	public function test_send():Void
	{
		// A frame of this page takes the place of the window that send() opens
		var frame = Browser.document.createIFrameElement();
		Browser.document.body.appendChild(frame);
		var opened = 0;
		var window:Dynamic = Browser.window;
		var open = window.open;
		window.open = function():Dynamic
		{
			opened++;
			return frame.contentWindow;
		};
		(frame.contentWindow : Dynamic).print = function() {};

		var job = new PrintJob();
		job.jobName = "two pages";
		job.selectPaperSize(PaperSize.LETTER);
		Assert.isTrue(job.start());
		job.addPage(createPage(0xFF0000));
		var options = new PrintJobOptions(true);
		options.pixelsPerInch = 144;
		job.addPage(createPage(0x00FF00), new Rectangle(-10, -20, 15, 10), options);

		var red = job.__bitmapData[0];
		Assert.equals(30, red.width);
		Assert.equals(40, red.height);
		// The part of the page left of and above its origin is there too
		Assert.equals(0xFFFF0000, red.getPixel32(0, 0));
		Assert.equals(0xFFFF0000, red.getPixel32(29, 39));
		var green = job.__bitmapData[1];
		Assert.equals(30, green.width);
		Assert.equals(20, green.height);
		Assert.equals(0xFF00FF00, green.getPixel32(0, 0));
		Assert.equals(0xFF00FF00, green.getPixel32(29, 19));

		job.send();
		job.send();
		window.open = open;
		Assert.equals(1, opened);
		Assert.isFalse(PrintJob.active);

		var document = frame.contentDocument;
		Assert.equals("two pages", document.title);
		Assert.isTrue(document.head.innerHTML.indexOf("size: 612pt 792pt") != -1);
		var images = document.body.getElementsByTagName("img");
		Assert.equals(2, images.length);
		// Twice the pixels, on the same paper
		Assert.equals("30px", (cast images[0] : js.html.Element).style.width);
		Assert.equals("40px", (cast images[0] : js.html.Element).style.height);
		Assert.equals("15px", (cast images[1] : js.html.Element).style.width);
		Assert.equals("10px", (cast images[1] : js.html.Element).style.height);
		Assert.equals(1, document.body.getElementsByClassName("page-break").length);
		haxe.Timer.delay(function() Browser.document.body.removeChild(frame), 1000);
	}
	#end
}
