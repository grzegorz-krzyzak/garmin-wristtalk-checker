// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;

//! The photos of "Help us" after the grid: the result's groups in turn, each photo with its title and its
//! stamp (the date and the version); a group that does not fit goes to the next photo - readable first, the
//! number of photos second. Pure: heights in, the groups of each photo out.
module Pages {

    //! `groups`: each group's height with its gap; `fixed`: a photo's own (title, gap, stamp); `area`: what a
    //! photo may take. Returns the groups' indexes of each photo - never an empty photo: a group taller than
    //! the area takes a photo of its own.
    function split(groups as Array<Number>, fixed as Number, area as Number) as Array<Array<Number> > {
        var pages = [] as Array<Array<Number> >;
        var page = [] as Array<Number>;
        var used = fixed;
        for (var i = 0; i < groups.size(); i++) {
            if (page.size() > 0 && used + groups[i] > area) {
                pages.add(page);
                page = [] as Array<Number>;
                used = fixed;
            }
            page.add(i);
            used += groups[i];
        }
        pages.add(page);
        return pages;
    }
}
