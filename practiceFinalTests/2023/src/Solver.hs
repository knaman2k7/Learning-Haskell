module Solver where

import Data.List
import Data.Char

import Types
import WordData
import Clues
import Examples
import Data.IntMap (split)
import Control.Monad
import Data.Text.Internal.Fusion.Size (isEmpty)
import Types (ParseTree(Reversal))
import Data.Map (argSet)

------------------------------------------------------
-- Part I

punctuation :: String
punctuation 
  = "';.,-!?"

cleanUp :: String -> String
cleanUp s = map toLower $ filter (`notElem` punctuation) s

split2 :: [a] -> [([a], [a])]
split2 xs = [ splitAt n xs | n <- [1 .. (length xs - 1) ]]

split3 :: [a] -> [([a], [a], [a])]
split3 xs = concatMap splitLeft (split2 xs)
  where
    splitLeft (left, right) = 
      [ (prefix, middle, right) 
      | (prefix, middle) <- (left,[]) : split2 left ]

uninsert :: [a] -> [([a], [a])]
uninsert xs = filter (not . null . fst) $ map removeMiddle (split3 xs)
  where
    removeMiddle (left,middle,right) = (middle, left ++ right)

-- Uncomment these functions when you have defined the above.
split2M :: [a] -> [([a], [a])]
split2M xs
  = sxs ++ [(y, x) | (x, y) <- sxs] 
  where
    sxs = split2 xs

split3M :: [a] -> [([a], [a], [a])]
split3M xs
  = sxs ++ [(z, y, x) | (x, y, z) <- sxs]
  where
    sxs = split3 xs


------------------------------------------------------
-- Part II

matches :: String -> ParseTree -> Bool
matches s (Synonym s') = s `elem` (synonyms s')
matches s (Anagram _ s') = (sort s) == (sort s')
matches s (Reversal _ pt) = matches (reverse s) pt
matches s (Insertion _ pt1 pt2) = 
  or [ matches middle pt1 && matches spread pt2 | (middle, spread) <- uninsert s ]
matches s (Charade _ pt1 pt2) = 
  or [ matches left pt1 && matches right pt2 | (left,right) <- split2 s ]

evaluate :: Parse -> Int -> [String]
evaluate (definition, _, parseTree) enumaration = 
  [
    answer | answer <- synonyms $ unwords definition
    , length answer == enumaration
    , matches answer parseTree
  ]

------------------------------------------------------
-- Part III

-- Given...
parseWordplay :: [String] -> [ParseTree]
parseWordplay ws
  = concat [parseSynonym ws,
            parseAnagram ws,
            parseReversal ws,
            parseInsertion ws,
            parseCharade ws]
    
parseSynonym :: [String] -> [ParseTree]
parseSynonym xs
  | null $ synonyms combined = []
  | otherwise = [Synonym combined]
  where
    combined = unwords xs


parseAnagram :: [String] -> [ParseTree]
parseAnagram xs = 
  [ Anagram left (concat right) 
  | (left, right) <- split2M xs, 
      unwords left `elem` anagramIndicators ]

parseReversal :: [String] -> [ParseTree]
parseReversal xs = 
  [
    Reversal left parseTree
    | (left, right) <- split2M xs, 
    unwords left `elem` reversalIndicators,
    parseTree <- parseWordplay right
  ]

parseInsertion :: [String] -> [ParseTree]
parseInsertion xs = 
  map (\(Insertion ind ptl ptr) -> Insertion ind ptr ptl) (search envelopeIndicators)
  ++ search insertionIndicators
  where
  search wordList = [
    Insertion ind parseTreeLeft parseTreeRight
    | (arg1,ind,arg2) <- split3 xs,
    unwords ind `elem` wordList,
    parseTreeLeft <- parseWordplay arg1,
    parseTreeRight <- parseWordplay arg2
    ]


-- try changing these changes: split3M
parseCharade :: [String] -> [ParseTree]
parseCharade xs = 
  map (\(Charade ind ptl ptr) -> Charade ind ptr ptl) (search afterIndicators) 
  ++ search beforeIndicators
  where
    search wordList = [
      Charade ind parseTreeLeft parseTreeRight
      | (arg1,ind,arg2) <- split3 xs,
      unwords ind `elem` wordList,
      parseTreeLeft <- parseWordplay arg1,
      parseTreeRight <- parseWordplay arg2
      ]

-- Given...
parseClue :: Clue -> [Parse]
parseClue clue@(s, n)
  = parseClueText (words (cleanUp s))

parseClueText :: [String] -> [Parse]
parseClueText xs = 
  [
    (def, link, parseTree) | 
    (def, link, potentialTree) <- split3M xs,
    unwords link `elem` linkWords,
    not $ null $ synonyms $ unwords def,
    parseTree <- parseWordplay potentialTree
  ]

solve :: Clue -> [Solution]
solve (clue,len) = [
  ( (clue,len), parse, sol )
  | parse <- parseClueText $ words $ cleanUp clue,
  sol <- evaluate parse len
  ]


------------------------------------------------------
-- Some additional test functions

-- Returns the solution(s) to the first k clues.
-- The nub removes duplicate solutions arising from the
-- charade parsing rule.
solveAll :: Int -> [[String]]
solveAll k
  = map (nub . map getSol . solve . (clues !!)) [0..k-1]

getSol :: Solution -> String
getSol (_, _, sol) = sol

showAll
  = mapM_ (showSolutions . solve . (clues !!)) [0..23]
