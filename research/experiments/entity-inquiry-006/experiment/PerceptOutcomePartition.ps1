class PerceptOutcomePartition {
    static [int[]] Partition([string[]]$Outcomes) {
        [int[]]$labels=[int[]]::new($Outcomes.Length)
        [int]$next=0
        for ([int]$i=0;$i -lt $Outcomes.Length;$i++) {
            [int]$found=-1
            for ([int]$j=0;$j -lt $i;$j++) {
                if ([string]::Equals($Outcomes[$i],$Outcomes[$j],[StringComparison]::Ordinal)) { $found=$labels[$j];break }
            }
            if ($found -lt 0) { $found=$next;$next++ }
            $labels[$i]=$found
        }
        return $labels
    }
}
