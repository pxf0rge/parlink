<?php

declare(strict_types=1);

require dirname(__DIR__) . '/bootstrap.php';

use Parlink\Services\LawGameQuestionGrader;

$grader = new LawGameQuestionGrader();
$failed = 0;

function assertTrue(bool $cond, string $msg): void
{
    global $failed;
    if ($cond) {
        echo "OK  {$msg}\n";
        return;
    }
    $failed++;
    echo "FAIL {$msg}\n";
}

$q = ['question_type' => 'multiple_choice', 'explanation' => 'x'];
$r = $grader->grade($q, ['optionId' => 3], ['optionId' => 3], 'multiple_choice');
assertTrue($r['isCorrect'] === true, 'mcq correct');
$r = $grader->grade($q, ['optionId' => 3], ['optionId' => 1], 'multiple_choice');
assertTrue($r['isCorrect'] === false, 'mcq incorrect');

$r = $grader->grade(['question_type' => 'dial'], ['correctValue' => 18, 'tolerance' => 0], ['selected' => 18], 'dial');
assertTrue($r['isCorrect'] === true, 'dial correct');
$r = $grader->grade(['question_type' => 'dial'], ['correctValue' => 18, 'tolerance' => 0], ['selected' => 17], 'dial');
assertTrue($r['isCorrect'] === false, 'dial incorrect');

$r = $grader->grade(
    ['question_type' => 'ranking'],
    ['correctOrder' => ['a', 'b', 'c']],
    ['orderedIds' => ['a', 'b', 'c']],
    'ranking'
);
assertTrue($r['isCorrect'] === true, 'ranking correct');

$r = $grader->grade(
    ['question_type' => 'fill_blank'],
    ['correct' => '۴'],
    ['text' => '۴'],
    'fill_blank'
);
assertTrue($r['isCorrect'] === true, 'fill blank correct');

exit($failed === 0 ? 0 : 1);
