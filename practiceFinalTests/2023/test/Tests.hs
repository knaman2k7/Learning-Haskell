module Main where

import Control.Exception (SomeException, try)
import qualified Control.Exception as E
import Control.Monad (forM)
import Data.List (nub, sort)
import System.Exit (exitFailure, exitSuccess)

import Types
import Clues
import Examples
import Solver

--------------------------------------------------------------------------
-- Tiny test harness

data Test = Test String (IO (Either String ()))

(==>) :: (Show a, Eq a) => (String, a) -> a -> Test
(name, actual) ==> expected = Test name $ do
  r <- try (E.evaluate (actual == expected))
  return $ case r of
    Left ex     -> Left ("exception: " ++ takeWhile (/= '\n') (show (ex :: SomeException)))
    Right True  -> Right ()
    Right False -> Left ("expected: " ++ show expected ++ "\n      got:      " ++ show actual)
infix 1 ==>

-- As above, but ignoring the order of the elements
(~~>) :: (Show a, Ord a) => (String, [a]) -> [a] -> Test
(name, actual) ~~> expected = (name, sort actual) ==> sort expected
infix 1 ~~>

section :: String -> [Test] -> IO (Int, Int)
section title ts = do
  putStrLn ("\n== " ++ title ++ " ==")
  rs <- forM ts $ \(Test n act) -> do
    r <- act
    case r of
      Right () -> putStrLn ("  PASS  " ++ n) >> return True
      Left msg -> putStrLn ("  FAIL  " ++ n ++ "\n      " ++ msg) >> return False
  let p = length (filter id rs)
  putStrLn ("  " ++ show p ++ "/" ++ show (length rs) ++ " passed")
  return (p, length rs)

--------------------------------------------------------------------------
-- Part I (taken from the examples in the specification)

cleanUpTests, split2Tests, split3Tests, uninsertTests :: [Test]
cleanUpTests =
  [ ("cleanUp \"half-baked\"", cleanUp "half-baked") ==> "halfbaked"
  , ("cleanUp \"Haskell - everyone's favourite language!\"",
     cleanUp "Haskell - everyone's favourite language!")
      ==> "haskell  everyones favourite language"
  ]
split2Tests =
  [ ("split2 \"\"", split2 "") ~~> []
  , ("split2 [1,2,3,4]", split2 [1,2,3,4 :: Int])
      ~~> [([1],[2,3,4]),([1,2],[3,4]),([1,2,3],[4])]
  ]
split3Tests =
  [ ("split3 (words \"a sample word play\")", split3 (words "a sample word play"))
      ~~> [ (["a"],["sample"],["word","play"])
          , (["a"],["sample","word"],["play"])
          , (["a","sample"],["word"],["play"])
          , (["a"],[],["sample","word","play"])
          , (["a","sample"],[],["word","play"])
          , (["a","sample","word"],[],["play"])
          ]
  ]
uninsertTests =
  [ ("uninsert \"abcde\"", uninsert "abcde")
      ~~> [("b","acde"),("bc","ade"),("bcd","ae"),("c","abde"),("cd","abe"),("d","abce")]
  , ("uninsert \"ache\"", uninsert "ache") ~~> [("c","ahe"),("ch","ae"),("h","ace")]
  , ("uninsert [1,2]", uninsert [1,2 :: Int]) ~~> []
  ]

--------------------------------------------------------------------------
-- Part II

matchesTests, evaluateTests :: [Test]
matchesTests =
  [ ("matches \"road\" (Synonym \"street\")", matches "road" (Synonym "street")) ==> True
  , ("matches \"road\" (Synonym \"apricot\")", matches "road" (Synonym "apricot")) ==> False
  ] ++
  concat [ [ ("matches " ++ show yes ++ " (trees !! " ++ show i ++ ")", matches yes t) ==> True
           , ("matches " ++ show no  ++ " (trees !! " ++ show i ++ ")", matches no t)  ==> False
           ]
         | (i, (yes, no), t) <- zip3 [0 :: Int ..] strings trees ]
evaluateTests =
  [ ("evaluate (figParses !! " ++ show i ++ ") 7", evaluate p 7) ~~> r
  | (i, p, r) <- zip3 [0 :: Int ..] figParses [[],[],["rotates"],[]] ] ++
  [ ("evaluate (parses !! " ++ show i ++ ") " ++ show n, evaluate p n) ~~> r
  | (i, (p, n), r) <- zip3 [0 :: Int ..] (zip parses enumerations) answers ]

-- Solutions to the first 19 clues
answers :: [[String]]
answers =
  [["concern","problem"],["rotates"],["redshank"],["master"],["edam"],
   ["repaid"],["amnesty"],["remainder"],["sustain"],["loire"],["cabin"],
   ["snappy"],["fremantle"],["nasty"],["rotate"],["inapt"],
   ["kensington"],["defiant"],["speed"]]

--------------------------------------------------------------------------
-- Part III

synonymTests, anagramTests, reversalTests, insertionTests, charadeTests,
  parseClueTests, solveTests :: [Test]
synonymTests =
  [ ("parseSynonym \"great\"", parseSynonym (words "great")) ~~> [Synonym "great"]
  , ("parseSynonym \"at home\"", parseSynonym (words "at home")) ~~> [Synonym "at home"]
  , ("parseSynonym \"triangular mollusc\"", parseSynonym (words "triangular mollusc")) ~~> []
  ]
anagramTests =
  [ ("parseAnagram \"mixed bag\"", parseAnagram (words "mixed bag")) ~~> [Anagram ["mixed"] "bag"]
  , ("parseAnagram \"bag mixed\"", parseAnagram (words "bag mixed")) ~~> [Anagram ["mixed"] "bag"]
  , ("parseAnagram \"changed the car\"", parseAnagram (words "changed the car"))
      ~~> [Anagram ["changed"] "thecar"]
  , ("parseAnagram \"fruit cake\"", parseAnagram (words "fruit cake")) ~~> []
  ]
reversalTests =
  [ ("parseReversal \"go backwards\"", parseReversal (words "go backwards"))
      ~~> [Reversal ["backwards"] (Synonym "go")]
  , ("parseReversal \"backwards go\"", parseReversal (words "backwards go"))
      ~~> [Reversal ["backwards"] (Synonym "go")]
  , ("parseReversal \"mixed bag\"", parseReversal (words "mixed bag")) ~~> []
  , ("parseReversal \"back at home\"", parseReversal (words "back at home"))
      ~~> [ Reversal ["back"] (Synonym "at home")
          , Reversal ["back"] (Charade [] (Synonym "at") (Synonym "home")) ]
  ]
insertionTests =
  [ ("parseInsertion \"back in business\"", parseInsertion (words "back in business"))
      ~~> [Insertion ["in"] (Synonym "back") (Synonym "business")]
  , ("parseInsertion \"work around town\"", parseInsertion (words "work around town"))
      ~~> [Insertion ["around"] (Synonym "town") (Synonym "work")]
  , ("parseInsertion \"back pain\"", parseInsertion (words "back pain")) ~~> []
  , ("parseInsertion \"was back in time\"", parseInsertion (words "was back in time"))
      ~~> [ Insertion ["in"] (Reversal ["back"] (Synonym "was")) (Synonym "time")
          , Insertion ["in"] (Charade [] (Synonym "was") (Synonym "back")) (Synonym "time") ]
  ]
charadeTests =
  [ ("parseCharade \"stop go\"", parseCharade (words "stop go"))
      ~~> [Charade [] (Synonym "stop") (Synonym "go")]
  , ("parseCharade \"stop and go\"", parseCharade (words "stop and go"))
      ~~> [ Charade ["and"] (Synonym "stop") (Synonym "go")
          , Charade [] (Synonym "stop") (Charade [] (Synonym "and") (Synonym "go"))
          , Charade [] (Charade [] (Synonym "stop") (Synonym "and")) (Synonym "go") ]
  , ("parseCharade \"go after stop\"", parseCharade (words "go after stop"))
      ~~> [ Charade [] (Synonym "go") (Charade [] (Synonym "after") (Synonym "stop"))
          , Charade [] (Charade [] (Synonym "go") (Synonym "after")) (Synonym "stop")
          , Charade ["after"] (Synonym "stop") (Synonym "go") ]
  ]
parseClueTests =
  [ ("parseClue (clues !! 0)", parseClue (clues !! 0))
      ~~> [(["business"],[],Synonym "worry"),(["worry"],[],Synonym "business")]
  , ("parseClue (clues !! 1)", parseClue (clues !! 1)) ~~> figParses
  , ("length (parseClue (clues !! 16))", length (parseClue (clues !! 16))) ==> 72
  ]
solveTests =
  ( ("solve (clues !! 1)", solve (clues !! 1))
      ~~> [(("New toaster revolves",7), (["revolves"],[],Anagram ["new"] "toaster"), "rotates")] ) :
  [ solveTest i r | (i, r) <- zip [0 ..] answers ]

solveTest :: Int -> [String] -> Test
solveTest i r
  = ("solutions to clue " ++ show i, nub (map getSol (solve (clues !! i)))) ~~> r

--------------------------------------------------------------------------
-- Part IV (unassessed, so not included in the total)

hiddenWordTests :: [Test]
hiddenWordTests =
  [ solveTest i r | (i, r) <- zip [19 ..] [["ling"],["edward"],["hera"],["large"],["tofu"]] ]

main :: IO ()
main = do
  rs <- sequence
    [ section "Part I: cleanUp"            cleanUpTests
    , section "Part I: split2"             split2Tests
    , section "Part I: split3"             split3Tests
    , section "Part I: uninsert"           uninsertTests
    , section "Part II: matches"           matchesTests
    , section "Part II: evaluate"          evaluateTests
    , section "Part III: parseSynonym"     synonymTests
    , section "Part III: parseAnagram"     anagramTests
    , section "Part III: parseReversal"    reversalTests
    , section "Part III: parseInsertion"   insertionTests
    , section "Part III: parseCharade"     charadeTests
    , section "Part III: parseClue"        parseClueTests
    , section "Part III: solve"            solveTests
    ]
  _ <- section "Part IV: hidden words (unassessed)" hiddenWordTests
  let (p, t) = foldr (\(a, b) (c, d) -> (a + c, b + d)) (0, 0) rs
  putStrLn ("\nTOTAL (Parts I-III): " ++ show p ++ "/" ++ show t ++ " tests passed")
  if p == t then exitSuccess else exitFailure
