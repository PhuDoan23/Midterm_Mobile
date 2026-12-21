"""ETS TOEIC Test 10 — Part 6 (Q131-146) & Part 7 (Q147-200) structured dataset."""

from __future__ import annotations

# Part 6: 4 Passage Groups (131 - 146)
PART6_GROUPS = [
    {
        "group_code": "131-134",
        "part": 6,
        "title": "Questions 131-134 refer to the following memo.",
        "passage_type": "memo",
        "passage": (
            "To: All Employees\n"
            "Subject: Server Maintenance Reminder\n"
            "Date: March 11\n\n"
            "Please be advised it is time for the IT department to ------- (131) mandatory server "
            "maintenance and updates. ------- (132). There will be no Internet service in the building "
            "from 7:00 P.M. Wednesday, March 12, until 9:00 A.M. Thursday, March 13. In addition, "
            "please note there will be no remote access available. Therefore, you will not be able "
            "to log in to the server from outside the office.\n\n"
            "------- (133) this regularly scheduled maintenance, you will not have access to your "
            "e-mail, calendar, or contacts. Employees should plan accordingly. We ------- (134) any "
            "inconvenience this may cause."
        ),
        "shuffle_q": False,  # Part 6 follows blank order inside passage
        "questions": [
            {
                "number": 131,
                "text": "Question 131 (choose the best word to fill blank 131):",
                "options": {"A": "suggest", "B": "perform", "C": "cancel", "D": "revise"},
                "answer": "B",
                "hint": "Cụm từ 'perform maintenance' = thực hiện/tiến hành bảo trì.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 132,
                "text": "Question 132 (choose the best sentence to fill blank 132):",
                "options": {
                    "A": "The updates will be e-mailed to all employees.",
                    "B": "Please reply if you would like to participate.",
                    "C": "The process will begin tomorrow evening.",
                    "D": "A memo will be distributed indicating the start time.",
                },
                "answer": "C",
                "hint": "Ngày gửi là March 11 và câu sau nói tối thứ Tư March 12 lúc 7:00 P.M. → khớp với 'tomorrow evening' (C).",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 133,
                "text": "Question 133 (choose the best word to fill blank 133):",
                "options": {"A": "During", "B": "Now", "C": "When", "D": "Finally"},
                "answer": "A",
                "hint": "Trước cụm danh từ 'this regularly scheduled maintenance' cần giới từ 'During' (Trong suốt).",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 134,
                "text": "Question 134 (choose the best word to fill blank 134):",
                "options": {"A": "regret", "B": "regretting", "C": "regrettable", "D": "regrettably"},
                "answer": "A",
                "hint": "Sau chủ ngữ 'We' cần động từ chia ở hiện tại đơn: 'We regret any inconvenience...'.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "135-138",
        "part": 6,
        "title": "Questions 135-138 refer to the following letter.",
        "passage_type": "letter",
        "passage": (
            "22 April\n\n"
            "Ms. Anna Schoorl\n"
            "Rodezand 334\n"
            "3011 AV Rotterdam\n"
            "Netherlands\n\n"
            "Dear Ms. Schoorl,\n\n"
            "Congratulations on your remarkable ------- (135) in the Netherlands, Belgium, and Luxembourg. "
            "Your region has improved its on-time delivery performance for each of the past seven quarters.\n\n"
            "------- (136).\n\n"
            "I am pleased to offer you a promotion to Director of European Operations. The position "
            "------- (137) in Hamburg, Germany. I realize that relocating may be difficult for you. "
            "------- (138), I certainly hope that you will take time to consider this opportunity. "
            "Please call me at your earliest convenience so that we can discuss any concerns you may have.\n\n"
            "Thank you for being a part of the Unocity Shipping family.\n\n"
            "Sincerely,\n"
            "Xia Hsu, Director of Operations\n"
            "Unocity Shipping, Inc."
        ),
        "shuffle_q": False,
        "questions": [
            {
                "number": 135,
                "text": "Question 135 (choose the best word to fill blank 135):",
                "options": {"A": "speeches", "B": "shops", "C": "visits", "D": "efforts"},
                "answer": "D",
                "hint": "Chúc mừng vì những 'nỗ lực' (efforts) đáng kể đã cải thiện hiệu suất giao hàng.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 136,
                "text": "Question 136 (choose the best sentence to fill blank 136):",
                "options": {
                    "A": "Such work deserves recognition.",
                    "B": "Please meet with your assistant.",
                    "C": "It was shipped about a week ago.",
                    "D": "I will be in Belgium next month.",
                },
                "answer": "A",
                "hint": "Câu trước khen thành tích 7 quý liên tiếp, đoạn sau đề xuất thăng chức → câu nối hợp lý là 'Such work deserves recognition.'",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 137,
                "text": "Question 137 (choose the best option to fill blank 137):",
                "options": {"A": "was based", "B": "is based", "C": "basing", "D": "bases"},
                "answer": "B",
                "hint": "Diễn tả sự thật hiện tại về địa điểm làm việc dùng bị động hiện tại đơn 'is based in'.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 138,
                "text": "Question 138 (choose the best transition to fill blank 138):",
                "options": {"A": "In addition", "B": "For instance", "C": "However", "D": "Similarly"},
                "answer": "C",
                "hint": "Hai câu đối lập: chuyển chỗ ở có thể khó khăn. Tuy nhiên (However), tôi hy vọng bạn sẽ cân nhắc.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "139-142",
        "part": 6,
        "title": "Questions 139-142 refer to the following e-mail.",
        "passage_type": "email",
        "passage": (
            "To: Wu Investment Services employees\n"
            "From: Eileen Suen, Office Manager\n"
            "Re: Jacob Wu\n"
            "Date: 15 August\n\n"
            "To All Staff,\n\n"
            "As many of you are aware, Jacob Wu, our long-standing Chief Executive Officer, ------- (139) "
            "on 1 October. Twenty years ago, Mr. Wu set out to create a Hong Kong-based services firm "
            "with an international scope. ------- (140). Wu Investment Services currently serves clients "
            "in seventeen countries, 95 percent of whom have chosen to invest with us for the long term.\n\n"
            "Mr. Wu will be ------- (141) by Thomas Wu, his son, who has served as Vice President of "
            "Wu Investment Services for the past four years.\n\n"
            "A gathering will be held on 28 September to celebrate Mr. Wu's ------- (142) career. "
            "I will send further information about the event closer to the date. Thank you.\n\n"
            "Eileen"
        ),
        "shuffle_q": False,
        "questions": [
            {
                "number": 139,
                "text": "Question 139 (choose the best option to fill blank 139):",
                "options": {"A": "retired", "B": "will be retiring", "C": "would retire", "D": "was to retire"},
                "answer": "B",
                "hint": "Email gửi ngày 15 August nói về kế hoạch ngày 1 October (tương lai) → chọn 'will be retiring'.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 140,
                "text": "Question 140 (choose the best sentence to fill blank 140):",
                "options": {
                    "A": "You will soon receive a formal invitation.",
                    "B": "The event will take place in the staff room.",
                    "C": "He certainly achieved his goal.",
                    "D": "There, he graduated with academic distinction.",
                },
                "answer": "C",
                "hint": "Câu trước nói mục tiêu lập công ty tầm vóc quốc tế, câu sau nêu hiện đang phục vụ khách hàng ở 17 nước → 'He certainly achieved his goal.'",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 141,
                "text": "Question 141 (choose the best word to fill blank 141):",
                "options": {"A": "succeeded", "B": "achieved", "C": "accomplished", "D": "resolved"},
                "answer": "A",
                "hint": "Cụm 'be succeeded by + người' = được kế nhiệm bởi ai.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 142,
                "text": "Question 142 (choose the best word to fill blank 142):",
                "options": {"A": "promising", "B": "technical", "C": "foremost", "D": "distinguished"},
                "answer": "D",
                "hint": "'distinguished career' = sự nghiệp xuất sắc/lẫy lừng (phù hợp với lễ chia tay nghỉ hưu).",
                "shuffle_q": False,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "143-146",
        "part": 6,
        "title": "Questions 143-146 refer to the following memo.",
        "passage_type": "memo",
        "passage": (
            "From: Madeleine DeVries, Director of Operations\n"
            "To: All Employees\n"
            "Date: June 1\n"
            "Re: Travel Policy\n\n"
            "To help reduce ------- (143), the officers have voted to change the company's travel policy. "
            "The revised policy will be ------- (144) on June 15. From that point forward, employees "
            "traveling within the country will be required to submit their travel requests to the "
            "accounting office no later than three weeks before the date of departure. ------- (145).\n\n"
            "------- (146) exceptions to this policy will be decided on a case-by-case basis and must "
            "first be approved by the individual employee's supervisor."
        ),
        "shuffle_q": False,
        "questions": [
            {
                "number": 143,
                "text": "Question 143 (choose the best word to fill blank 143):",
                "options": {"A": "spend", "B": "spends", "C": "spender", "D": "spending"},
                "answer": "D",
                "hint": "Sau động từ 'reduce' cần danh từ chỉ chi tiêu → 'spending'.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 144,
                "text": "Question 144 (choose the best word to fill blank 144):",
                "options": {"A": "instituted", "B": "examined", "C": "purchased", "D": "overturned"},
                "answer": "A",
                "hint": "'institute a policy' = ban hành/áp dụng chính sách.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 145,
                "text": "Question 145 (choose the best sentence to fill blank 145):",
                "options": {
                    "A": "The accounting office will be closed for renovations next week.",
                    "B": "Travel is important for maintaining relationships with clients.",
                    "C": "The officers periodically review and revise key company policies.",
                    "D": "Requests for international travel must be sent at least one month in advance.",
                },
                "answer": "D",
                "hint": "Câu trước nêu hạn nộp cho công tác trong nước (3 tuần) → câu tiếp theo bổ sung cho công tác quốc tế (1 tháng).",
                "shuffle_q": False,
                "shuffle_a": True,
            },
            {
                "number": 146,
                "text": "Question 146 (choose the best word to fill blank 146):",
                "options": {"A": "Any", "B": "Additional", "C": "Previous", "D": "These"},
                "answer": "A",
                "hint": "'Any exceptions to this policy...' = Bất kỳ trường hợp ngoại lệ nào đối với chính sách này.",
                "shuffle_q": False,
                "shuffle_a": True,
            },
        ],
    },
]

# Part 7: Single, Double, and Triple Passage Groups (147 - 200)
PART7_GROUPS = [
    {
        "group_code": "147-148",
        "part": 7,
        "title": "Questions 147-148 refer to the following receipt.",
        "passage_type": "single_receipt",
        "passage": (
            "Siobhan's Toronto, Ontario\n"
            "April 14   09:23 a.m.   Dine-in\n"
            "Order: 55234   Server: Antonio K.\n\n"
            "1 Medium Coffee      $2.25\n"
            "  No sugar\n"
            "  No milk\n"
            "1 Large Coffee       $2.75\n"
            "  3 sugars\n"
            "  No milk\n"
            "2 Croissants         $4.00\n"
            "----------------------------\n"
            "Subtotal             $9.00\n"
            "HST 13%              $1.17\n"
            "Total               $10.17\n\n"
            "*********************************************\n"
            "Tell us how we did today and get a free medium coffee!\n"
            "Just fill out our online survey at www.siobhans.ca/survey.\n"
            "You will be given a code to receive a free medium coffee "
            "when you buy any regular-priced pastry."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 147,
                "text": "What type of business most likely provided the receipt?",
                "options": {"A": "A caterer", "B": "A vegetable market", "C": "A cafe", "D": "An online retailer"},
                "answer": "C",
                "hint": "Hóa đơn bán cà phê và bánh sừng bò (croissants), có 'Dine-in' và 'Server' → quán cà phê (A cafe).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 148,
                "text": "How much money can survey participants save?",
                "options": {"A": "$2.25", "B": "$2.75", "C": "$4.00", "D": "$9.00"},
                "answer": "A",
                "hint": "Hoàn thành khảo sát được tặng 'a free medium coffee', giá trên hóa đơn là $2.25.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "149-150",
        "part": 7,
        "title": "Questions 149-150 refer to the following advertisement.",
        "passage_type": "single_advertisement",
        "passage": (
            "Country Gardening Today\n\n"
            "Growing plants can be easy. It just takes knowing the right tips and tricks. "
            "That's why our award-winning Country Gardening Today is the most widely read "
            "gardening magazine in all of New Zealand. Most of our readers say they had never "
            "planted a single seed before ordering our magazine, and now they take pride in "
            "their beautiful flowers and scrumptious vegetables. Our articles cover every aspect "
            "of gardening, and they are written by expert landscape designers, horticulturists, "
            "and botanists. This fun and practical magazine also offers do-it-yourself landscaping "
            "ideas, product recommendations (no ads!), and step-by-step guides. Don't miss this "
            "spectacular offer! Subscribe before the end of February and save 25% off the retail "
            "cover price! Just go to www.countrygardeningtoday.com."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 149,
                "text": "For whom is the advertisement most likely intended?",
                "options": {
                    "A": "Beginning gardeners",
                    "B": "Landscape designers",
                    "C": "Plant store owners",
                    "D": "Magazine publishers",
                },
                "answer": "A",
                "hint": "'Most of our readers say they had never planted a single seed before...' → người mới bắt đầu làm vườn.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 150,
                "text": "According to the advertisement, what does the magazine feature?",
                "options": {
                    "A": "Product advertisements",
                    "B": "Gardening tips from readers",
                    "C": "Articles by gardening professionals",
                    "D": "Botanical artwork",
                },
                "answer": "C",
                "hint": "Bài viết được chấp bút bởi 'expert landscape designers, horticulturists, and botanists' (chuyên gia làm vườn).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "151-152",
        "part": 7,
        "title": "Questions 151-152 refer to the following e-mail.",
        "passage_type": "single_email",
        "passage": (
            "To: Pedro Alamilla\n"
            "From: Emma Golding\n"
            "Date: 16 April\n"
            "Subject: Labels\n\n"
            "Dear Pedro,\n\n"
            "Per your request, below is the text for the labels for the new \"Think Green Paper\" line. "
            "The labels will be placed on the edge of the packaged reams of paper, so their size should "
            "not exceed 3 cm by 8 cm. The design should include the tree graphic we discussed yesterday. "
            "The text should read as follows:\n"
            "  • Think Green Paper\n"
            "  • 100% from recycled products\n"
            "  • 90 g/m2 bond\n"
            "  • Bright white\n\n"
            "Please create a true-to-size and true-to-color sample version of the label by Wednesday, "
            "21 April, and send it to the attention of my assistant, Dora Kensington. I will be out of "
            "the office on Wednesday, but I will review the sample and approve it as soon as I am back "
            "in the office on Thursday morning.\n\n"
            "Emma"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 151,
                "text": "Who most likely is Mr. Alamilla?",
                "options": {
                    "A": "An administrative assistant",
                    "B": "A graphic designer",
                    "C": "An accountant",
                    "D": "A store manager",
                },
                "answer": "B",
                "hint": "Ông Pedro được nhờ thiết kế nhãn mác (kích thước, hình cây, màu sắc mẫu) → nhà thiết kế đồ họa.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 152,
                "text": "What is indicated about the sample?",
                "options": {
                    "A": "It will include an image.",
                    "B": "It will be larger than its final version.",
                    "C": "It will be printed with green ink.",
                    "D": "It will require Ms. Kensington's approval.",
                },
                "answer": "A",
                "hint": "'The design should include the tree graphic...' → nhãn mẫu sẽ có hình ảnh (tree graphic).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "153-154",
        "part": 7,
        "title": "Questions 153-154 refer to the following online chat discussion.",
        "passage_type": "single_chat",
        "passage": (
            "Artie Jeffers [5:40 P.M.]\n"
            "Sun Jung, the overhead lights in the conference room are blinking oddly. I called the "
            "maintenance hotline, but no one answered. Is anyone from maintenance still in for the day?\n\n"
            "Sun Jung Park [5:41 P.M.]\n"
            "Oh no! We have a meeting there in 20 minutes with the Larkspur executives. Try sending a "
            "message to Patty Grant. She is the head of maintenance and usually works late.\n\n"
            "Artie Jeffers [5:45 P.M.]\n"
            "Good news! Patty has already responded. A crew is on the way now to address the problem."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 153,
                "text": "Why does Mr. Jeffers write to Ms. Park?",
                "options": {
                    "A": "To schedule a meeting",
                    "B": "To find out whether she can work late",
                    "C": "To ask about staff availability",
                    "D": "To postpone an upcoming event",
                },
                "answer": "C",
                "hint": "Ông Artie hỏi 'Is anyone from maintenance still in for the day?' → hỏi xem còn nhân viên bảo trì làm việc không.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 154,
                "text": "At 5:41 P.M., what does Ms. Park most likely mean when she writes, \"Oh no\"?",
                "options": {
                    "A": "She did not set up the conference room.",
                    "B": "She cannot find Ms. Grant's phone number.",
                    "C": "She is unable to attend an executive meeting.",
                    "D": "She is concerned about a maintenance issue.",
                },
                "answer": "D",
                "hint": "Ngay sau 'Oh no!' cô giải thích có cuộc họp với ban lãnh đạo Larkspur sau 20 phút nữa → lo lắng về sự cố đèn.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "155-157",
        "part": 7,
        "title": "Questions 155-157 refer to the following form.",
        "passage_type": "single_form",
        "passage": (
            "Bill Gallardo's Suits\n"
            "Item details\n"
            "  Purchaser:   Richard Sawyer\n"
            "  Garment:     #PC36 (navy/wool)\n"
            "  Price:       $89.99    Tax: $5.40\n"
            "  Alteration:  no charge (see remarks)\n"
            "  Sold By:     Larry Wei\n"
            "  Assigned to: Florian Gartner\n\n"
            "Alterations\n"
            "  Jacket:  Collar: ___ | Sleeves: shorten | Shoulders: ___ | Length: ___ | Waist: ___\n"
            "  Pants:   Waist: ___  | Length: ___      | Thigh: ___     | Knee: ___   | Hem: ___\n\n"
            "Remarks:\n"
            "  clerical error during initial measurement"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 155,
                "text": "Who most likely is Mr. Wei?",
                "options": {"A": "A tailor", "B": "A designer", "C": "A salesperson", "D": "A business owner"},
                "answer": "C",
                "hint": "Trên phiếu ghi rõ 'Sold By: Larry Wei' → nhân viên bán hàng (salesperson).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 156,
                "text": "Where does the item not fit Mr. Sawyer correctly?",
                "options": {"A": "On his legs", "B": "On his arms", "C": "Around his neck", "D": "Around his waist"},
                "answer": "B",
                "hint": "Mục chỉnh sửa ghi 'Sleeves: shorten' (lên lai/rút ngắn tay áo) → không vừa ở cánh tay.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 157,
                "text": "Why will the alterations be free?",
                "options": {
                    "A": "A coupon was redeemed.",
                    "B": "The item was purchased online.",
                    "C": "The item was sold with a defect.",
                    "D": "A staff member made a mistake.",
                },
                "answer": "D",
                "hint": "Ghi chú: 'clerical error during initial measurement' (nhầm lẫn khi ghi số đo ban đầu) → lỗi của nhân viên.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "158-160",
        "part": 7,
        "title": "Questions 158-160 refer to the following customer review.",
        "passage_type": "single_review",
        "passage": (
            "Posted by Padma Pradhan on Friday, September 23, at 12:34 P.M.\n\n"
            "I took my mobile phone to the Vivi's Tech Fix location on Rivas Boulevard and 23rd Street "
            "for help with a cracked screen. I dropped off the phone on a Tuesday afternoon, and by "
            "Wednesday morning I had received a quote by e-mail letting me know the cost to fix it. "
            "I called to accept the quote and give my credit card number, and I was able to pick up "
            "the mobile the next day on my way home from work — as good as new. If you are looking for "
            "responsible professionals, Vivi's Tech Fix is the right place.\n\n"
            "While I was in the store picking up my mobile, another customer came in. She was also "
            "picking up a damaged mobile; however, the technicians had informed her that the device "
            "could not be fixed because of severe water damage, so she owed them nothing. I was "
            "impressed that customers can get a free diagnostic from the technicians and don't need "
            "to pay anything if a device is beyond repair."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 158,
                "text": "What is implied about Vivi's Tech Fix?",
                "options": {
                    "A": "It has multiple stores.",
                    "B": "It was recently established.",
                    "C": "It repairs mobile phones only.",
                    "D": "It accepts payment by credit card only.",
                },
                "answer": "A",
                "hint": "Cụm 'the Vivi's Tech Fix location on Rivas Boulevard and 23rd Street' ngụ ý cửa hàng có nhiều chi nhánh.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 159,
                "text": "When did Ms. Pradhan pick up her mobile phone?",
                "options": {"A": "On Tuesday", "B": "On Wednesday", "C": "On Thursday", "D": "On Friday"},
                "answer": "C",
                "hint": "Gửi chiều thứ Ba, nhận báo giá sáng thứ Tư, gọi đồng ý và lấy lại 'the next day' → thứ Năm (Thursday).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 160,
                "text": "In paragraph 2, line 5, the word \"beyond\" is closest in meaning to",
                "options": {
                    "A": "superior to",
                    "B": "very costly to",
                    "C": "in immediate need of",
                    "D": "outside the reach of",
                },
                "answer": "D",
                "hint": "'beyond repair' = không thể sửa được nữa / vượt ngoài khả năng sửa chữa (outside the reach of).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "161-163",
        "part": 7,
        "title": "Questions 161-163 refer to the following memo.",
        "passage_type": "single_memo",
        "passage": (
            "PLEASE READ IMMEDIATELY\n\n"
            "To: All Staff\n"
            "From: Information Technology Services\n"
            "Date: July 28\n\n"
            "Last night, we experienced an outage of the main webmail server that has affected e-mail "
            "and web service throughout the company. — [1] —. Our host server, webmail.raass.net, failed "
            "overnight, and this has interrupted our mail service. — [2] —. As a result, it takes much "
            "longer to open e-mail. In many cases, accounts may not respond at all.\n\n"
            "At this moment, service has still not been fully restored. We are investigating the cause "
            "of the problem and working to resolve it. — [3] —. We will keep you posted with further "
            "notices via automated voice messages, so please do not ignore your phone. We apologize for "
            "the inconvenience. — [4] —."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 161,
                "text": "What does the memo explain?",
                "options": {
                    "A": "How passwords should be changed",
                    "B": "How to apply for new e-mail accounts",
                    "C": "Why staff have received so many voice messages",
                    "D": "Why staff have had difficulty accessing e-mails",
                },
                "answer": "D",
                "hint": "Thông báo giải thích nguyên nhân sự cố máy chủ webmail khiến việc mở email chậm hoặc không phản hồi.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 162,
                "text": "What are employees asked to do?",
                "options": {
                    "A": "Contact the help desk",
                    "B": "Post messages on a board",
                    "C": "Update their user information",
                    "D": "Wait for further announcements",
                },
                "answer": "D",
                "hint": "'We will keep you posted with further notices via automated voice messages, so please do not ignore your phone.'",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 163,
                "text": (
                    "In which of the positions marked [1], [2], [3], and [4] does the following sentence best belong?\n"
                    "\"Unfortunately, it is unclear when that will happen.\""
                ),
                "options": {"A": "[1]", "B": "[2]", "C": "[3]", "D": "[4]"},
                "answer": "C",
                "hint": "'that' quy chiếu đến việc khắc phục xong sự cố ('working to resolve it') ở câu ngay trước [3].",
                "shuffle_q": True,
                "shuffle_a": False,
            },
        ],
    },
    {
        "group_code": "164-167",
        "part": 7,
        "title": "Questions 164-167 refer to the following e-mail.",
        "passage_type": "single_email",
        "passage": (
            "To: jgonzalez@centralavemarketing.com\n"
            "From: pamison@dantonpubliclibrary.org\n"
            "Subject: Library update\n"
            "Date: May 10\n"
            "Attachment: Volunteer opportunities\n\n"
            "Dear Ms. Gonzalez,\n\n"
            "Thank you for your generosity in donating to the Danton Public Library once again last "
            "year. Because of donations from you and others, we were able to purchase twenty new "
            "computers for our patrons' use. — [1] —. We also acquired a new collection of nonfiction "
            "books for our children's room.\n\n"
            "At this time, I would like to tell you about another project we hope to complete with "
            "additional funds: converting many of our old, worn-out books into electronic files to help "
            "preserve their content for future use. This is a costly endeavor. — [2] —. If you are able "
            "to contribute even a small amount toward this new goal, it would be greatly appreciated.\n\n"
            "If you are unable to make another monetary donation, please consider helping us complete "
            "some small renovation projects that we have scheduled for this year. — [3] —. A list of "
            "those projects is attached. We hope you will find one that interests you. — [4] —. We look "
            "forward to working alongside enthusiastic and engaged community members like yourself "
            "to ensure the library's future success.\n\n"
            "Sincerely,\n"
            "Peter Amison, Community Outreach Coordinator\n"
            "Danton Public Library"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 164,
                "text": "Why did Mr. Amison send the e-mail to Ms. Gonzalez?",
                "options": {
                    "A": "Because she has a history of helping the library",
                    "B": "Because she is overseeing a new project",
                    "C": "Because she wrote a book about the town of Danton",
                    "D": "Because she is a frequent user of the library's computers",
                },
                "answer": "A",
                "hint": "'Thank you for your generosity in donating... once again last year' → bà từng nhiều lần quyên góp cho thư viện.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 165,
                "text": "What is most likely true about Ms. Gonzalez?",
                "options": {
                    "A": "She is a retired librarian.",
                    "B": "She has applied for a job at the library.",
                    "C": "She owns a book scanner.",
                    "D": "She is a resident of Danton.",
                },
                "answer": "D",
                "hint": "Thư gọi bà là 'engaged community members like yourself' → cư dân địa phương ở Danton.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 166,
                "text": "What current project is the Danton Public Library trying to complete?",
                "options": {
                    "A": "Purchasing new books",
                    "B": "Replacing old computers",
                    "C": "Transferring books to electronic format",
                    "D": "Reorganizing the nonfiction section",
                },
                "answer": "C",
                "hint": "'converting many of our old, worn-out books into electronic files' → số hóa sách.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 167,
                "text": (
                    "In which of the positions marked [1], [2], [3], and [4] does the following sentence best belong?\n"
                    "\"It will require both financial resources from dedicated patrons and additional staff hours.\""
                ),
                "options": {"A": "[1]", "B": "[2]", "C": "[3]", "D": "[4]"},
                "answer": "B",
                "hint": "Giải thích rõ cho câu 'This is a costly endeavor.' ngay trước vị trí [2].",
                "shuffle_q": True,
                "shuffle_a": False,
            },
        ],
    },
    {
        "group_code": "168-171",
        "part": 7,
        "title": "Questions 168-171 refer to the following online chat discussion.",
        "passage_type": "single_chat",
        "passage": (
            "Maria Jacinto [10:24 A.M.]: Good morning, everyone. I want to welcome Aika Okura to the chat.\n"
            "Aika Okura [10:24 A.M.]: Hi! I'm glad that my bookstore is able to cosponsor the writers' conference this year. It is a great new opportunity for us.\n"
            "Maria Jacinto [10:25 A.M.]: We are, too. We have expanded the conference to two days, so the additional sponsorship is a huge help. A larger conference means more sessions and additional hotel arrangements.\n"
            "Arthur Rufo [10:26 A.M.]: Speaking of the hotels... The Rowtown Hotel was great last year, but it is booked for the dates we need this time around. The Fairmount at Clark has availability for October 17 and 18, though. It might be better since they have a larger meeting space and more options for the buffet.\n"
            "Maria Jacinto [10:28 A.M.]: That sounds good. Can you send us the pricing details?\n"
            "Arthur Rufo [10:29 A.M.]: They can offer a special room rate for conference attendees, too. As soon as I have the details, I'll e-mail everyone.\n"
            "Maria Jacinto [10:30 A.M.]: Great. How are we doing with the keynote speaker?\n"
            "Aika Okura [10:31 A.M.]: Delara Lette has tentatively agreed.\n"
            "Arthur Rufo [10:32 A.M.]: Oh, I loved her latest mystery! I can see why it became a best seller so quickly.\n"
            "Aika Okura [10:33 A.M.]: Yes, she's great, and I've heard she's also a wonderful speaker. She has another engagement in October in London, and she wants to make certain she can do both events. She will confirm by the end of the week.\n"
            "Maria Jacinto [10:34 A.M.]: OK. It sounds like things are coming together. I'll check in again on Friday."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 168,
                "text": "What is true about Ms. Okura?",
                "options": {
                    "A": "She publishes novels.",
                    "B": "She owns a business.",
                    "C": "She has previously met Ms. Lette.",
                    "D": "She has helped organize conferences.",
                },
                "answer": "B",
                "hint": "Cô nói 'my bookstore is able to cosponsor...' → cô sở hữu một doanh nghiệp (hiệu sách).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 169,
                "text": "What is indicated about the conference?",
                "options": {
                    "A": "It will take place in London.",
                    "B": "It has more than one sponsor.",
                    "C": "It is being held for the first time.",
                    "D": "It will offer discounted rates until Friday.",
                },
                "answer": "B",
                "hint": "Từ khóa 'cosponsor' và 'additional sponsorship' cho thấy hội nghị có nhiều hơn một nhà tài trợ.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 170,
                "text": "At 10:28 A.M., what does Ms. Jacinto mean when she writes, \"That sounds good\"?",
                "options": {
                    "A": "She is pleased with the proposed conference site.",
                    "B": "She thinks the cost of the hotel is reasonable.",
                    "C": "She wants to join Mr. Rufo at the buffet.",
                    "D": "She prefers the Rowtown Hotel.",
                },
                "answer": "A",
                "hint": "Cô đang đồng tình với đề xuất chọn khách sạn Fairmount at Clark làm địa điểm tổ chức hội nghị.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 171,
                "text": "Who most likely is Ms. Lette?",
                "options": {"A": "An event planner", "B": "A travel agent", "C": "An author", "D": "A bookseller"},
                "answer": "C",
                "hint": "Arthur nói 'loved her latest mystery! ... became a best seller' → tác giả tiểu thuyết trinh thám.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "172-175",
        "part": 7,
        "title": "Questions 172-175 refer to the following article in a company newsletter.",
        "passage_type": "single_article",
        "passage": (
            "Employee News\n\n"
            "We would like to extend our congratulations to Alicia Portalska, who will be our new Vice "
            "President of Marketing from January 1. This follows last week's news of Vice President Louis "
            "Larson's retirement at the end of the year.\n\n"
            "Ms. Portalska joined us as a trainee marketing assistant four years ago and was recently "
            "promoted to marketing director. We would like to thank Ms. Portalska for her dedication and "
            "outstanding contribution to the marketing department. Her work has had a significant impact "
            "on our sales figures. It is in part thanks to her tireless efforts that we have exceeded our "
            "sales targets this year. Congratulations, Ms. Portalska! Your example is an inspiration to us all."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 172,
                "text": "What is the purpose of the article?",
                "options": {
                    "A": "To inform staff about sales targets",
                    "B": "To give notice of an employee's promotion",
                    "C": "To outline this year's marketing strategy",
                    "D": "To announce that an employee has received an award",
                },
                "answer": "B",
                "hint": "Chúc mừng Alicia Portalska trở thành Phó chủ tịch Marketing mới từ 1/1 → thông báo thăng chức.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 173,
                "text": "What does the article indicate about Ms. Portalska?",
                "options": {
                    "A": "She is popular.",
                    "B": "She works hard.",
                    "C": "She is innovative.",
                    "D": "She lacks experience.",
                },
                "answer": "B",
                "hint": "Cụm 'dedication' và 'tireless efforts' (nỗ lực không mệt mỏi) = làm việc rất chăm chỉ.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 174,
                "text": "The word \"outstanding\" in paragraph 2, line 5, is closest in meaning to",
                "options": {"A": "pending", "B": "complete", "C": "remarkable", "D": "unexpected"},
                "answer": "C",
                "hint": "'outstanding contribution' = đóng góp nổi bật/xuất sắc (remarkable).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 175,
                "text": "What is indicated about this year's final sales figures?",
                "options": {
                    "A": "They were better than anticipated.",
                    "B": "They were the same as last year's figures.",
                    "C": "They were discussed at a recent staff meeting.",
                    "D": "They were announced at a ceremony on Friday.",
                },
                "answer": "A",
                "hint": "'we have exceeded our sales targets this year' = vượt chỉ tiêu, tốt hơn dự kiến.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "176-180",
        "part": 7,
        "title": "Questions 176-180 refer to the following e-mail and text message.",
        "passage_type": "double_email_text",
        "passage": (
            "--- Document 1: E-mail ---\n"
            "To: Astrid Martin <amartin@elpost.com>\n"
            "From: Quail Airlines <reservations@quailairlines.com>\n"
            "Subject: Flight Confirmation\n"
            "Date: 15 March\n\n"
            "Dear Ms. Martin,\n"
            "The flight information for the ticket you purchased today is below.\n"
            "  Traveler: Ms. Astrid Martin | Flight Number: QA566 | Seat: 18D | Confirmation Number: EV4363592\n"
            "  Date of Travel: 10 April | Departing: Brussels, Belgium, 10:35 A.M. | Arriving: Toronto, Canada, 1:00 P.M.\n"
            "  Boarding Time: 9:35 A.M. to 10:05 A.M.\n"
            "  Baggage Reservation: 1 checked bag, 1 carry-on bag\n\n"
            "On the day of travel, proceed to the Quail Airlines counter to receive your boarding pass "
            "and check in your baggage. As a Quail Travel Card member, you are allowed one checked bag "
            "and one carry-on bag free of cost. See the chart below for an explanation of baggage charges.\n"
            "  Checked Bag: 1 bag $0.00 | 2 bags $30.00 | 3 bags $60.00 | 4 bags $90.00\n"
            "  Carry-On:    1 bag $0.00\n\n"
            "In the event of an airline delay of more than three (3) hours, you may use your Quail Travel "
            "Card to enter our Quail Preferred Clubroom. There you may relax, use our high-speed wireless "
            "Internet service, and enjoy complimentary food and refreshments at our snack bar.\n\n"
            "--- Document 2: Text Message ---\n"
            "To: Astrid Martin\n"
            "From: Quail Airlines Flight QA566\n"
            "Date: 10 April, 6:00 A.M.\n\n"
            "This text message alert is to inform you that your flight QA 566 today to Toronto, Canada, "
            "has been delayed 4 hours due to poor weather conditions. Boarding will now begin at 1:35 P.M. "
            "We apologize for any inconvenience."
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 176,
                "text": "What is true about Ms. Martin?",
                "options": {
                    "A": "She is from Canada.",
                    "B": "She is flying with a group.",
                    "C": "She is taking a business trip.",
                    "D": "She is a Quail Travel Card member.",
                },
                "answer": "D",
                "hint": "Email nêu rõ 'As a Quail Travel Card member, you are allowed...'",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 177,
                "text": "How much must Ms. Martin pay for her bags?",
                "options": {"A": "$0.00", "B": "$30.00", "C": "$60.00", "D": "$90.00"},
                "answer": "A",
                "hint": "Cô đặt 1 hành lý ký gửi và 1 hành lý xách tay, thành viên thẻ được miễn phí hoàn toàn ($0.00).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 178,
                "text": "Why was the text message sent to Ms. Martin?",
                "options": {
                    "A": "To confirm her ticket purchase",
                    "B": "To notify her of a price increase",
                    "C": "To inform her of a time change",
                    "D": "To tell her what departure gate to use",
                },
                "answer": "C",
                "hint": "Tin nhắn thông báo chuyến bay bị hoãn 4 tiếng và đổi giờ lên máy bay sang 1:35 P.M.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 179,
                "text": "What can Ms. Martin receive on April 10?",
                "options": {
                    "A": "A free travel bag",
                    "B": "A free snack",
                    "C": "A free seat upgrade",
                    "D": "A free flight reassignment",
                },
                "answer": "B",
                "hint": "Hoãn 4 tiếng (>3 tiếng) → được vào Quail Preferred Clubroom hưởng đồ ăn nhẹ/nước uống miễn phí.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 180,
                "text": "In the text message, the word \"poor\" in paragraph 1, line 3, is closest in meaning to",
                "options": {"A": "bad", "B": "weak", "C": "little", "D": "thick"},
                "answer": "A",
                "hint": "'poor weather conditions' = điều kiện thời tiết xấu (bad).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "181-185",
        "part": 7,
        "title": "Questions 181-185 refer to the following e-mails.",
        "passage_type": "double_email",
        "passage": (
            "--- Document 1: E-mail ---\n"
            "To: custserv@xanthusflowers.co.uk\n"
            "From: mnair@nortraxpetrol.co.uk\n"
            "Date: 27 July\n"
            "Subject: Order #9871\n\n"
            "Dear Sir or Madam:\n\n"
            "On 24 July, I placed an online order for £180 for three arrangements of white roses and pink "
            "lilies on behalf of my company, Nortrax Petroleum. The flowers were meant to be delivered by "
            "10 A.M. the following day for a company banquet that evening.\n\n"
            "Unfortunately, the flowers did not arrive until noon. Moreover, the bouquets consisted of pink "
            "and white carnations. Worst of all, many of the flowers were either wilted or were shedding "
            "petals and thus could not be used to decorate the banquet room as planned. I was surprised and "
            "disappointed to be let down by Xanthus Flowers, a company we at Nortrax Petroleum have come to "
            "trust and depend on over the last five years.\n\n"
            "Since the flowers were for a one-time event, a replacement order is not really an option. "
            "Consequently, I would like to receive a refund.\n\n"
            "Thank you for your attention to this matter.\n\n"
            "Sincerely,\n"
            "Mindy Nair, Corporate Event Coordinator, Nortrax Petroleum\n\n"
            "--- Document 2: E-mail ---\n"
            "To: mnair@nortraxpetrol.co.uk\n"
            "From: custserv@xanthusflowers.co.uk\n"
            "Date: 28 July\n"
            "Subject: Order #9871\n\n"
            "Dear Ms. Nair,\n\n"
            "We sincerely apologize for the problems you recently experienced with your order. We have "
            "recently transitioned to a larger facility and have experienced a few challenges as we adjust. "
            "It is our goal to provide on-time delivery and high-quality flowers for every order. We regret "
            "that this order did not live up to our high standards.\n\n"
            "A refund cheque in the amount of £180 has been issued to your company. Because we are at fault, "
            "we would like to offer you a 20% discount plus free delivery on your next order.\n\n"
            "Thank you for being a loyal customer. We look forward to serving you again in the near future.\n\n"
            "Regards,\n"
            "Bill McCabe, Customer Service Manager"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 181,
                "text": "When did the banquet organized by Nortrax Petroleum take place?",
                "options": {"A": "On July 24", "B": "On July 25", "C": "On July 27", "D": "On July 28"},
                "answer": "B",
                "hint": "Đặt hoa ngày 24/7, giao 'the following day' (25/7) cho bữa tiệc tối hôm đó.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 182,
                "text": "What is NOT true about the flowers mentioned by Ms. Nair?",
                "options": {
                    "A": "Their condition was unacceptable.",
                    "B": "They were the wrong kind.",
                    "C": "They were too expensive.",
                    "D": "They were delivered late.",
                },
                "answer": "C",
                "hint": "Bà phàn nàn giao trễ, sai loại hoa, hoa héo — không hề nói hoa quá đắt.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 183,
                "text": "What is suggested about Ms. Nair?",
                "options": {
                    "A": "She works for an event-planning company.",
                    "B": "She would like to have flowers delivered monthly.",
                    "C": "She ordered more flower arrangements than she needed.",
                    "D": "She has done business with Xanthus Flowers in the past.",
                },
                "answer": "D",
                "hint": "'have come to trust and depend on over the last five years' → từng hợp tác trong 5 năm qua.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 184,
                "text": "What does Mr. McCabe offer that Ms. Nair was not expecting?",
                "options": {
                    "A": "A discount on a future order",
                    "B": "Free delivery for all future purchases",
                    "C": "A refund for the entire cost of an order",
                    "D": "New flowers to replace some unsatisfactory ones",
                },
                "answer": "A",
                "hint": "Cô chỉ yêu cầu hoàn tiền, còn Bill tặng thêm giảm giá 20% + freeship cho đơn hàng tiếp theo (không phải mọi đơn sau này).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 185,
                "text": "What is mentioned about Xanthus Flowers?",
                "options": {
                    "A": "It is known for its fast service.",
                    "B": "It is operating from a new location.",
                    "C": "It recently purchased delivery vehicles.",
                    "D": "It plans to expand its selection of flowers.",
                },
                "answer": "B",
                "hint": "'We have recently transitioned to a larger facility' → mới chuyển sang cơ sở mới lớn hơn.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "186-190",
        "part": 7,
        "title": "Questions 186-190 refer to the following Web page, order form, and e-mail.",
        "passage_type": "triple_web_form_email",
        "passage": (
            "--- Document 1: Web Page (http://www.singhsupplies.com) ---\n"
            "Singh Supplies LLC\n"
            "Singh Supplies LLC is your leading source for shipping and packaging materials. Our founder, "
            "Chatar Singh, started the business more than 30 years ago, when he coined the company's motto, "
            "\"Expect the best for less.\"\n\n"
            "How do we, his children and grandchildren, make his pledge a reality today? We buy all materials "
            "in bulk and pass the savings along to our customers. You will receive the lowest prices and "
            "highest quality as well as the most attentive customer service in the shipping-supplies business.\n"
            "  ✓ Each order is filled within 24 hours.\n"
            "  ✓ You may phone, fax, e-mail, or text your order.\n"
            "  ✓ Customer service agents are available 24 hours a day, 7 days a week.\n"
            "  ✓ Five shipping centers in the Northeast minimize costs and shorten delivery times.\n\n"
            "This is our satisfaction guarantee: If you are not completely satisfied, you may return your "
            "order within 10 days of purchase for a full refund. After 10 days you may return an order for "
            "a credit that is valid for up to one year. Please note that the cost of return shipping is the "
            "responsibility of the customer.\n\n"
            "--- Document 2: Order Form ---\n"
            "Singh Supplies LLC\n"
            "Date: July 10 | Name: Montjoy Antiques, attn. Shipping Department\n"
            "Shipping address: 102 Danbury Street, Valleyville, New Hampshire 03038\n"
            "  MB 01267 | cardboard box (large)  | Qty 80  | Unit $1.75  | Total $140.00\n"
            "  MB 01257 | cardboard box (medium) | Qty 200 | Unit $1.50  | Total $300.00\n"
            "  MB 01268 | reinforced crate       | Qty 50  | Unit $15.78 | Total $789.00\n"
            "  TR 01345 | tape roll              | Qty 30  | Unit $2.90  | Total $87.00\n"
            "  BW 01456 | bubble wrap roll       | Qty 10  | Unit $5.60  | Total $56.00\n"
            "  Subtotal: $1,372.00 | Delivery charge: $140.12 | Total: $1,512.12\n\n"
            "--- Document 3: E-mail ---\n"
            "To: Jung Hee Kim <jhk@montjoyantiques.com>\n"
            "From: Francine Mayo <fmayo@montjoyantiques.com>\n"
            "Date: August 12\n"
            "Subject: Order problem\n\n"
            "Hi, Jung Hee,\n"
            "I just checked with our deliveries department and I am pleased that our July 10 order was "
            "delivered promptly by Singh Supplies as usual. However, now that we've finally moved the "
            "items into the warehouse, it appears we inadvertently ordered far too many of the sturdy crates. "
            "We use this item rarely, so it could take us years to go through this many. In addition, they're "
            "big, so we've had to stack several in the restoration department, where space is already at a "
            "premium. Could you contact Achint Singh today and find out if we can send half of them back? "
            "Please forward me any instructions he gives you and I'll take it from there.\n\n"
            "Thank you!\n"
            "Fran"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 186,
                "text": "What is indicated about Singh Supplies?",
                "options": {
                    "A": "It is a relatively new business.",
                    "B": "It is operated by members of a family.",
                    "C": "It ships its products all over the world.",
                    "D": "It manufactures the products that it sells.",
                },
                "answer": "B",
                "hint": "Chatar Singh sáng lập, hiện 'his children and grandchildren' điều hành → doanh nghiệp gia đình.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 187,
                "text": "Which aspect of business does the Web page emphasize?",
                "options": {
                    "A": "Attentive service to clients",
                    "B": "A wide selection of products",
                    "C": "Partnerships with other companies",
                    "D": "Conveniently located retail locations",
                },
                "answer": "A",
                "hint": "Nhấn mạnh 'most attentive customer service', hỗ trợ 24/7, xử lý đơn trong 24 giờ, cam kết hài lòng.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 188,
                "text": "In the e-mail, what does Ms. Mayo praise about Singh Supplies?",
                "options": {
                    "A": "It is easy to contact.",
                    "B": "It packs items securely.",
                    "C": "It delivers orders quickly.",
                    "D": "It sends product samples.",
                },
                "answer": "C",
                "hint": "'I am pleased that our July 10 order was delivered promptly' → giao hàng nhanh chóng.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 189,
                "text": "Which product does Ms. Mayo want to return?",
                "options": {"A": "MB 01257", "B": "MB 01268", "C": "TR 01345", "D": "BW 01456"},
                "answer": "B",
                "hint": "'sturdy crates' tương ứng với 'reinforced crate' mã sản phẩm MB 01268 trên hóa đơn.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 190,
                "text": "How will Mr. Singh most likely respond to Ms. Kim's request?",
                "options": {
                    "A": "By sending Ms. Mayo additional items",
                    "B": "By apologizing to Ms. Kim for an error",
                    "C": "By issuing a credit to Montjoy Antiques",
                    "D": "By giving Montjoy Antiques a full refund",
                },
                "answer": "C",
                "hint": "Mua ngày 10/7, yêu cầu trả ngày 12/8 (quá 10 ngày) → theo chính sách sẽ nhận tín dụng (credit) dùng trong 1 năm.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "191-195",
        "part": 7,
        "title": "Questions 191-195 refer to the following article, e-mail, and outline.",
        "passage_type": "triple_article_email_outline",
        "passage": (
            "--- Document 1: Article ---\n"
            "Tolley Praises Local Farms\n"
            "MANCHESTER (June 2) — Local horticulture expert Cassandra Tolley is scheduled to deliver "
            "a lecture Friday night at the Burton Auditorium in Manchester. The owner of Green Ridge Farm "
            "in nearby Windham County, Ms. Tolley will discuss the importance of supporting and promoting "
            "local farmers.\n\n"
            "A strong advocate for small-scale farmers and a small-scale farmer herself, Ms. Tolley has "
            "traveled extensively over the past few years to deliver her message of \"eating locally.\"\n"
            "\"If we make an effort to source our ingredients locally, we not only sustain and assist the "
            "local economy, we also encourage variety in the marketplace,\" says Ms. Tolley. \"And that "
            "is beneficial to consumers.\"\n"
            "\"Everyone should spend their weekends browsing the regional farmers' markets,\" she adds. "
            "\"It's the best place to get your groceries during the summer.\"\n\n"
            "Friday night's lecture begins at 7 P.M. It is free, but seating is limited. Please arrive early. "
            "To view a comprehensive listing of statewide summer farmers' markets, visit "
            "www.vermontfarmersmarkets.org.\n\n"
            "--- Document 2: E-mail ---\n"
            "To: Cook Today Writing Staff\n"
            "From: Zack Hernandez, Editor-in-Chief\n"
            "Re: Cassandra Tolley talk\n"
            "Date: June 8\n\n"
            "To all staff,\n"
            "Cassandra Tolley is giving a talk on Friday. Please let me know if you can go. I'm confident "
            "she'll provide some good material for an article on local growers. I had a chance to hear her "
            "speak last year at Green Ridge Farm. I found her not only brilliant but funny as well.\n\n"
            "Zack\n\n"
            "--- Document 3: Features Outline ---\n"
            "Features Outline for the August Issue of Cook Today Magazine\n"
            "  • Local Made Good  | Sourcing and showcasing local producers and ingredients | Writer: Ira Newton\n"
            "  • Herbs All Year   | Growing and maintaining an indoor kitchen herb garden | Writer: Makalah Young\n"
            "  • Vegan Delicious  | Modern, nutritious, organic vegan recipes             | Writer: Keyon Davis\n"
            "  • Amazing August   | A calendar of events in August                        | Writer: Jae-eun Park"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 191,
                "text": "What is the purpose of the article?",
                "options": {
                    "A": "To advertise a local business",
                    "B": "To discuss the local economy",
                    "C": "To promote an upcoming event",
                    "D": "To profile a new shopping market",
                },
                "answer": "C",
                "hint": "Bài báo giới thiệu buổi thuyết trình sắp tới của Cassandra Tolley vào tối thứ Sáu lúc 7 P.M.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 192,
                "text": "What does Ms. Tolley encourage people to do?",
                "options": {
                    "A": "Visit her Web site",
                    "B": "Read her book",
                    "C": "Grow their own produce",
                    "D": "Shop at farmers' markets",
                },
                "answer": "D",
                "hint": "'Everyone should spend their weekends browsing the regional farmers' markets.'",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 193,
                "text": "What is indicated about Mr. Hernandez?",
                "options": {
                    "A": "He is a friend of Ms. Tolley's.",
                    "B": "He organized Ms. Tolley's talk.",
                    "C": "He has visited Ms. Tolley's business.",
                    "D": "He is selling tickets to Ms. Tolley's talk.",
                },
                "answer": "C",
                "hint": "Ông từng nghe bà diễn thuyết năm ngoái tại 'Green Ridge Farm' (nông trại do bà Tolley làm chủ).",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 194,
                "text": "What featured article will help readers grow a garden inside their home?",
                "options": {
                    "A": "Local Made Good",
                    "B": "Herbs All Year",
                    "C": "Vegan Delicious",
                    "D": "Amazing August",
                },
                "answer": "B",
                "hint": "Mục 'Herbs All Year' có chủ đề 'Growing and maintaining an indoor kitchen herb garden'.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 195,
                "text": "Who most likely attended Ms. Tolley's talk?",
                "options": {"A": "Mr. Newton", "B": "Ms. Young", "C": "Mr. Davis", "D": "Ms. Park"},
                "answer": "A",
                "hint": "Zack gợi ý đi nghe để lấy tư liệu viết bài về 'local growers' → khớp với bài 'Local Made Good' của Ira Newton.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
    {
        "group_code": "196-200",
        "part": 7,
        "title": "Questions 196-200 refer to the following postcard, form, and e-mail.",
        "passage_type": "triple_postcard_form_email",
        "passage": (
            "--- Document 1: Postcard ---\n"
            "Madera Hotels Member Rewards — **April Specials**\n"
            "Make a reservation by April 30 for a three-night or longer stay at any of our hotels between "
            "April 1 and August 31, and receive a choice of:\n"
            "  (1) 20 points per dollar spent + 500 bonus points\n"
            "  (2) $50 restaurant gift card for use at any Madera Hotel restaurants\n"
            "  (3) 40% discount off spa services during your stay\n"
            "  (4) A discount on a car rental booked at the same time as your stay\n"
            "We appreciate our frequent customers and thank you for continuing to choose Madera Hotels.\n"
            "Recipient: Mr. Brian Carelli, 815 Irving St., New York, NY 10005\n\n"
            "--- Document 2: Customer Support Form (http://www.maderahotels/customersupport/form.com) ---\n"
            "Today's Date: July 14\n"
            "Property Name: The Grand Madera | Reservation Number: XWQ43R2\n"
            "Location: [X] Los Angeles  (Denver / New York / Washington, DC)\n"
            "Hotel Stay Start Date: May 12\n"
            "Name: Brian Carelli | Membership Number: B11932013\n"
            "Email: bcarelli@pointinvesting.com | Phone Number: 555-0101\n"
            "Comments/Concerns:\n"
            "I recently took advantage of your April Specials when I booked a stay at the Los Angeles Grand "
            "Madera for May. I requested the bonus points offer when I made my reservation online, but when "
            "I received my June Member Rewards statement, I noticed that the points had not been applied to "
            "my account. Please let me know if I will still receive the bonus points. Thank you.\n\n"
            "--- Document 3: E-mail ---\n"
            "To: Brian Carelli <bcarelli@pointinvesting.com>\n"
            "From: Oliver Beltran <obeltran@maderahotels.com>\n"
            "Date: July 16\n"
            "Subject: Your Inquiry - B11932013\n\n"
            "Dear Mr. Carelli,\n\n"
            "Thank you for being a valued member of the Madera Hotels Member Rewards program. We appreciate "
            "you choosing Madera for your business conferences and personal trips. I looked into your request, "
            "and it seems that you are correct; we did not credit your account with the bonus points for your "
            "stay. Instead, we sent the restaurant gift card to your business address. I apologize for this "
            "mistake and will credit your account right away. Also, to compensate for our mistake, I will "
            "double the offer.\n\n"
            "Sincerely,\n"
            "Oliver Beltran, Senior Manager, Customer Support, Madera Hotels"
        ),
        "shuffle_q": True,
        "questions": [
            {
                "number": 196,
                "text": "Why most likely did Mr. Carelli receive the postcard?",
                "options": {
                    "A": "He frequently reserves rooms at Madera Hotels.",
                    "B": "He rented a vehicle in May.",
                    "C": "He last visited a Madera Hotel in New York.",
                    "D": "He enjoys eating in hotel restaurants.",
                },
                "answer": "A",
                "hint": "Bưu thiếp gửi cho thành viên: 'We appreciate our frequent customers and thank you for continuing to choose Madera Hotels.'",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 197,
                "text": "What is likely true about Mr. Carelli's hotel stay?",
                "options": {
                    "A": "It was for a conference.",
                    "B": "It included a spa visit.",
                    "C": "It was at least three nights long.",
                    "D": "It was paid for in advance.",
                },
                "answer": "C",
                "hint": "Để hưởng ưu đãi April Specials, kỳ nghỉ phải từ 3 đêm trở lên ('three-night or longer stay').",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 198,
                "text": "According to the form, when did Mr. Carelli report an issue with his account?",
                "options": {"A": "On April 1", "B": "On May 12", "C": "On June 30", "D": "On July 14"},
                "answer": "D",
                "hint": "Biểu mẫu hỗ trợ khách hàng ghi rõ 'Today's Date: July 14'.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 199,
                "text": "What special April reward did Mr. Carelli mistakenly receive?",
                "options": {"A": "One", "B": "Two", "C": "Three", "D": "Four"},
                "answer": "B",
                "hint": "Email xác nhận gửi nhầm 'the restaurant gift card' → tương ứng với ưu đãi số (2) trên bưu thiếp.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
            {
                "number": 200,
                "text": "What does Mr. Beltran offer to do?",
                "options": {
                    "A": "Upgrade a membership",
                    "B": "Change a reservation",
                    "C": "Give additional bonus points",
                    "D": "Schedule a business conference",
                },
                "answer": "C",
                "hint": "'will credit your account right away. Also, to compensate for our mistake, I will double the offer.' → tặng gấp đôi điểm thưởng.",
                "shuffle_q": True,
                "shuffle_a": True,
            },
        ],
    },
]
