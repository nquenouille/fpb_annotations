xquery version "3.1";
(:~ : Non-standard extension functions, mainly used for the documentation. :)

module namespace pmf="http://www.tei-c.org/tei-simple/xquery/ext-html";
declare namespace tei="http://www.tei-c.org/ns/1.0";
import module namespace html="http://www.tei-c.org/tei-simple/xquery/functions";


(: Behaviour for facs :)
declare function pmf:facs-lb($config as map(*), $node as node(), $class as xs:string+, $content) {
    let $facs := replace(replace($node/@facs, '/[^/]*$', ''), 'iiif:', '')
    let $coords := (replace($node/@facs, '^.*/', ''))
    let $inside-table := boolean($node/ancestor::tei:table)
    return 
        if ($inside-table) then
            (<span class="{$class} line-marker" data-image="{$facs}" data-coords="{$coords}"/>,
                if ($node/@break = 'no') then 
                ()
            else
                text { ' ' }
            )
        else
        (
        <span class="{$class} line-marker" data-image="{$facs}" data-coords="{$coords}"/>,
        if ($node/@break = 'no') then
            ()
        else
            text { ' ' }
    )
};

(: Information for screenreaders, if no popover. :)
declare function pmf:sr-info(
    $config as map(*),
    $node as node(),
    $class as xs:string*,
    $content,
    $info as xs:string?
) {
    let $info-id := concat("info-desc-", util:uuid())
    return
        <span trigger="mouseenter focus click" aria-describedby="{$info-id}" class="sr-only {string-join($class, ' ')}">
            <span id="{$info-id}" class="sr-only">Info: {$info}</span>
        </span>
};

(: make tables more accessible :)
declare function pmf:caption (
    $config as map(*), 
    $node as node(), 
    $class as xs:string+, 
    $content
) {
    <caption>{$content}</caption>
};

declare function pmf:accessible-cell(
    $config as map(*),
    $node as node(),
    $class as xs:string+,
    $content,
    $type,
    $scope
) {
    element { if ($type = 'head') then 'th' else 'td' } {
        attribute class { $class },
        if ($node/@cols) then
            attribute colspan { $node/@cols }
        else
            (),
        if ($node/@rows) then
            attribute rowspan { $node/@rows }
        else
            (),
        if ($type = 'head' and $scope) then
            attribute scope { string($scope) }
        else
            (),
        html:apply-children($config, $node, $content)
    }
};
    
(: Behaviour for date :)
declare function pmf:date(
    $config as map(*),
    $node as node(),
    $class as xs:string*,
    $content
) {

    let $alternate :=
        if ($node/@when) then
            pmf:convertDates(string($node/@when))
        else if ($node/@from and $node/@notAfter) then    
            concat('von ', pmf:convertDates(string($node/@from)), ' an und nicht nach ', pmf:convertDates(string($node/@notAfter)))
        else if($node/@notBefore and $node/@to) then
            concat('Nicht vor ', pmf:convertDates(string($node/@notBefore)), ' und bis ', pmf:convertDates(string($node/@to)))
        else if ($node/@from and $node/@to) then
            concat(
                'von ',
                pmf:convertDates(string($node/@from)),
                ' bis ',
                pmf:convertDates(string($node/@to))
            )
        else if ($node/@from) then
            concat(
                'seit ',
                pmf:convertDates(string($node/@from))
            )
        else if ($node/@to) then
            concat(
                'bis ',
                pmf:convertDates(string($node/@to))
            )
        else if ($node/@notBefore and $node/@notAfter) then
            concat('nicht vor ', pmf:convertDates(string($node/@notBefore)), ' und nicht nach ', pmf:convertDates(string($node/@notAfter)))
        else if ($node/@notBefore) then
            concat('nicht vor ', pmf:convertDates(string($node/@notBefore)))
        else if ($node/@notAfter) then
            concat('nicht nach ', pmf:convertDates(string($node/@notAfter)))
        else ()
    
    let $machineDate :=
    (
        $node/@when,
        $node/@from,
        $node/@notBefore,
        $node/@to,
        $node/@notAfter
    )[1]
    
    let $default :=
        if ($machineDate) then
        <time datetime="{string($machineDate)}">
            {$content}
        </time>
    else
        $content
            
    let $desc-id := concat("date-desc-", util:uuid())
    return
        <pb-popover placement="right"
                    fallback-placement="bottom"
                    trigger="mouseenter focus click" aria-describedby="{$desc-id}" class="{string-join($class, ' ')}">
                {$default}
            <span slot="alternate">
                {$alternate}
            </span>
            <span id="{$desc-id}" class="sr-only">Tooltip Datum: {$alternate}</span>
        </pb-popover>
};
    
declare function pmf:convertDates($date as xs:string?) as xs:string? {
    let $date-pattern := matches($date, '^\d{4}-\d{2}-\d{2}$')
    let $year-month-pattern := matches($date, '^\d{4}-\d{2}$')
    let $month-day-pattern := matches($date, '^--\d{2}-\d{2}$')
    let $year-only-pattern := matches($date, '^\d{4}$') 
    let $day-only-pattern := matches($date, '^---\d{2}$')
    let $month-only-pattern := matches($date, '^--\d{2}$')
    let $months := ('Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember') 
    return
        if ($date-pattern) then 
            let $month := substring($date, 6, 2)
            let $month-index := xs:int($month)
            let $day := number(substring($date, 9, 2))
            let $year := substring($date, 1, 4) 
            return 
                concat($day, '. ', $months[$month-index], ' ', $year) 
        else if ($year-month-pattern) then
            let $month := substring($date, 6, 2)
            let $month-index := xs:int($month)
            let $year := substring($date, 1, 4)
            return 
                concat($months[$month-index], ' ', $year)
        else if ($month-day-pattern) then
            let $month := substring($date, 3, 2)
            let $month-index := xs:int($month)
            let $day := number(substring($date, 6,2))
            return 
                concat($day, '. ', $months[$month-index])
        else if ($day-only-pattern) then
            let $day := number(substring($date, 4, 2))
            return 
                concat($day, '. Tag eines unbekannten Monats')
        else if ($month-only-pattern) then
            let $month := substring($date, 3, 2)
            let $month-index := xs:int($month)
            return $months[$month-index]
        else if ($year-only-pattern) then
            let $year := substring($date, 1, 4)
            return 
                $year
        else ()
};

(: Behaviour for handshift :)
declare function pmf:segment-handshift(
    $config as map(*),
    $node as node(),
    $class as xs:string+,
    $content as item()*
) as item()* {

    let $default :=
        (
            $config?parameters?default-scribe,
            root($node)//scriptNote[1]/@scribeRef,
            "main"
        )[1]

    let $scribe :=
        normalize-space(
            replace(
                string(($node/@scribe, $default)[1]),
                '^#',
                ''
            )
        )

    return
        element span {
            attribute class { string-join($class, ' ') },
            attribute data-scribe { $scribe }
        }
};