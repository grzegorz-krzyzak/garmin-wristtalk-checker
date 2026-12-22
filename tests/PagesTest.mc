// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;

// The photos after the grid: groups in turn, a group that does not fit goes to the next photo

(:test)
function everythingThatFitsIsOnePhoto(logger as Test.Logger) as Boolean {
    var pages = Pages.split([60, 40], 80, 200);
    Test.assertEqual(pages.size(), 1);
    Test.assertEqual(pages[0].size(), 2);
    return true;
}

(:test)
function aGroupThatDoesNotFitGoesWholeToTheNextPhoto(logger as Test.Logger) as Boolean {
    // 80 + 60 + 40 = 180 fits; + 50 does not
    var pages = Pages.split([60, 40, 50, 20], 80, 200);
    Test.assertEqual(pages.size(), 2);
    Test.assertEqual(pages[0].toString(), [0, 1].toString());
    Test.assertEqual(pages[1].toString(), [2, 3].toString());
    return true;
}

(:test)
function aGroupTallerThanThePhotoTakesOneOfItsOwn(logger as Test.Logger) as Boolean {
    var pages = Pages.split([300, 20], 80, 200);
    Test.assertEqual(pages.size(), 2);
    Test.assertEqual(pages[0].toString(), [0].toString());
    return true;
}

(:test)
function exactlyTheAreaStillFits(logger as Test.Logger) as Boolean {
    Test.assertEqual(Pages.split([60, 60], 80, 200).size(), 1);
    return true;
}
